#!/usr/bin/env python3
"""
Incremental, 2027-safe daily sync for HKEX Main Board share buyback data.

- Dynamically discovers year shards (2024 .. hkt_today().year) via history_index.json.
- Fetches only newly published HKEX reports plus re-checks the latest 3 existing
  publish dates for amendments/late filings.
- Prunes daily reports/xlsx/xls beyond the rolling latest 35 publish dates.
- Recomputes companies_summary.json, daily_changes.json, history_{year}.json,
  history_index.json, and dates.json.
- Optionally triggers scripts/build_financials_5y.py --incremental (best-effort;
  errors are logged and never fail the buyback sync).
- Mirrors pwa/public/ -> docs/ with .nojekyll for GitHub Pages.

Uses ONLY Python 3.12 stdlib + openpyxl + xlrd.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from datetime import timedelta
from pathlib import Path
from typing import Dict, List, Set

ROOT = Path(__file__).resolve().parents[1]
BACKEND_DIR = ROOT / "pwa" / "backend"
PUBLIC_DIR = ROOT / "pwa" / "public"
DATA_DIR = PUBLIC_DIR / "data"
DOCS_DIR = ROOT / "docs"
FINANCIALS_SCRIPT = ROOT / "scripts" / "build_financials_5y.py"

KEEP_DAILY_DATES = 35
RECHECK_LATEST_COUNT = 3
CHANGE_LOOKBACK_DAYS = 30

sys.path.insert(0, str(BACKEND_DIR))
import buyback_engine as eng  # noqa: E402
import history_engine as hist  # noqa: E402


def _discover_dates_to_sync(
    existing_daily_dates: List[str],
    history_latest_pub: str,
    max_lookback_days: int = 60,
    max_new_dates: int = KEEP_DAILY_DATES,
) -> List[str]:
    """
    Find publish dates to fetch:
      - All available HKEX publish dates newer than the 3rd-latest known publish date
        (guarantees catching missed runs AND re-checking latest 3 dates for amendments).
    """
    known_sorted = sorted(set(existing_daily_dates), reverse=True)
    recheck_set: Set[str] = set(known_sorted[:RECHECK_LATEST_COUNT])
    anchor_cutoff = ""
    if len(known_sorted) >= RECHECK_LATEST_COUNT:
        anchor_cutoff = known_sorted[RECHECK_LATEST_COUNT - 1]
    elif history_latest_pub:
        anchor_cutoff = history_latest_pub

    today = eng.hkt_today()
    to_fetch: List[str] = []
    seen_older_known = 0
    for offset in range(max_lookback_days):
        d = today - timedelta(days=offset)
        if d.weekday() >= 5:
            continue
        iso = d.isoformat()
        url = eng.build_report_url(d)
        if eng._http_head_exists(url, timeout=6):
            if iso in recheck_set or not anchor_cutoff or iso >= anchor_cutoff:
                to_fetch.append(iso)
            else:
                # We have crossed strictly below our re-check anchor into already-synced dates
                seen_older_known += 1
                if seen_older_known >= 1:
                    break
            if len(to_fetch) >= max_new_dates:
                break

    # Ensure recheck_set dates are included even if anchor check stopped early
    for iso in sorted(recheck_set, reverse=True):
        if iso not in to_fetch and eng._http_head_exists(eng.build_report_url(iso), timeout=6):
            to_fetch.append(iso)

    return sorted(set(to_fetch), reverse=True)


def _prune_old_daily_files(data_dir: Path, keep_dates: Set[str]) -> int:
    """Remove daily reports/xlsx/xls files outside the rolling latest 35 publish dates."""
    removed = 0
    for sub, ext in (("reports", ".json"), ("xlsx", ".xlsx"), ("xls", ".xls")):
        subdir = data_dir / sub
        if not subdir.exists():
            continue
        for fpath in subdir.glob(f"*{ext}"):
            if fpath.stem not in keep_dates:
                fpath.unlink()
                removed += 1
    return removed


def _run_optional_financials_incremental() -> None:
    if not FINANCIALS_SCRIPT.exists():
        print("[sync] build_financials_5y.py not present; skipping financials refresh.")
        return
    print("[sync] Running build_financials_5y.py --incremental ...")
    try:
        proc = subprocess.run(
            [sys.executable, str(FINANCIALS_SCRIPT), "--incremental"],
            cwd=str(ROOT),
            timeout=240,
            check=False,
        )
        if proc.returncode != 0:
            print(f"[sync] WARNING: build_financials_5y.py exited with code {proc.returncode}; continuing buyback sync.")
        else:
            print("[sync] Financials incremental refresh completed.")
    except Exception as exc:
        print(f"[sync] WARNING: build_financials_5y.py failed ({exc}); continuing buyback sync.")


def _mirror_public_to_docs() -> None:
    if DOCS_DIR.exists():
        shutil.rmtree(DOCS_DIR)
    shutil.copytree(PUBLIC_DIR, DOCS_DIR)
    (DOCS_DIR / ".nojekyll").write_text("", encoding="utf-8")
    print("[sync] Mirrored pwa/public/ -> docs/ (with .nojekyll).")


def main(
    skip_financials: bool = False,
    mirror_docs: bool = True,
    max_lookback_days: int = 60,
    recompute_only: bool = False,
) -> None:
    reports_dir = DATA_DIR / "reports"
    xlsx_dir = DATA_DIR / "xlsx"
    xls_dir = DATA_DIR / "xls"
    for d in (reports_dir, xlsx_dir, xls_dir):
        d.mkdir(parents=True, exist_ok=True)

    today = eng.hkt_today()
    expected_years = list(range(2024, today.year + 1))

    # Load existing historical shards dynamically via history_index.json
    existing_records, existing_years = hist.load_all_shards_from_dir(DATA_DIR)
    history_latest_pub = ""
    hi_path = DATA_DIR / "history_index.json"
    if hi_path.exists():
        try:
            hi_meta = json.loads(hi_path.read_text(encoding="utf-8"))
            history_latest_pub = str(hi_meta.get("latest_publish_date") or "")
        except Exception:
            history_latest_pub = ""

    existing_daily_dates = sorted((p.stem for p in reports_dir.glob("*.json")), reverse=True)
    print(
        f"[sync] Loaded {len(existing_records)} existing history records "
        f"(years={existing_years}, target_range={expected_years[0]}..{expected_years[-1]}, "
        f"latest_pub={history_latest_pub or 'none'}, local_daily={len(existing_daily_dates)})"
    )

    fx_to_hkd, fx_updated_at = hist.fetch_fx_to_hkd()
    print(f"[sync] FX rates ({fx_updated_at}): {fx_to_hkd}")

    new_records: List[Dict] = []
    fetched_dates: List[str] = []
    stock_names: Dict[str, str] = {}
    stock_ids: Dict[str, int] = {}

    if not recompute_only:
        stock_names = dict(eng._STOCK_NAME_CACHE.get_names(force_refresh=True))
        stock_ids = eng._STOCK_NAME_CACHE.get_stock_ids(force_refresh=False)
        if not existing_records:
            # Cold start fallback: pull latest KEEP_DAILY_DATES reports
            dates_to_fetch = eng.find_available_publish_dates(limit=KEEP_DAILY_DATES, max_lookback_days=max_lookback_days)
        else:
            dates_to_fetch = _discover_dates_to_sync(
                existing_daily_dates=existing_daily_dates,
                history_latest_pub=history_latest_pub,
                max_lookback_days=max_lookback_days,
            )

        if not dates_to_fetch and not existing_daily_dates:
            raise RuntimeError("No HKEX buyback publish dates found.")

        print(f"[sync] Dates queued to fetch/re-check ({len(dates_to_fetch)}): {dates_to_fetch}")

        for pub_date in dates_to_fetch:
            print(f"[sync] Fetching HKEX buyback report for {pub_date} ...")
            try:
                report = eng.fetch_and_analyze_report(pub_date)
            except (FileNotFoundError, ValueError) as exc:
                print(f"[sync] Skipping {pub_date} (no valid trade rows / holiday): {exc}")
                continue
            api_dict = report.to_api_dict()
            (reports_dir / f"{pub_date}.json").write_text(
                json.dumps(api_dict, ensure_ascii=False, separators=(",", ":")),
                encoding="utf-8",
            )
            xlsx_bytes = eng.export_analysis_xlsx(report, price_decimals=2)
            (xlsx_dir / f"{pub_date}.xlsx").write_bytes(xlsx_bytes)
            (xls_dir / f"{pub_date}.xls").write_bytes(report.raw_bytes)
            fetched_dates.append(pub_date)

            for rec in report.all_records:
                rd = rec.to_dict()
                rd["publish_date"] = pub_date
                new_records.append(rd)
                if rec.name_matched:
                    stock_names[rec.code] = rec.name_zh
    else:
        cs_existing = DATA_DIR / "companies_summary.json"
        if cs_existing.exists():
            try:
                prev_cs = json.loads(cs_existing.read_text(encoding="utf-8"))
                for c in prev_cs.get("companies") or []:
                    if c.get("hkex_stock_id") is not None:
                        stock_ids[str(c["code"]).zfill(5)] = int(c["hkex_stock_id"])
            except Exception:
                pass

    # Also seed any local daily JSON records that might be newer than history shards
    if not existing_records and not new_records:
        for jp in sorted(reports_dir.glob("*.json")):
            data = json.loads(jp.read_text(encoding="utf-8"))
            pdate = data.get("publish_date") or jp.stem
            for rec in data.get("records", []) + data.get("late_records", []):
                rd = dict(rec)
                rd["publish_date"] = pdate
                new_records.append(rd)

    # Merge, filter >= 2024-01-01, deduplicate (newer publish_date wins for amendments)
    combined = hist.merge_and_dedup_records(
        list(existing_records) + list(new_records),
        min_trading_date=hist.MIN_TRADING_DATE,
    )
    if stock_names:
        hist.apply_stock_names(combined, stock_names)

    # Prune daily assets beyond rolling latest KEEP_DAILY_DATES publish dates
    all_daily_dates = sorted((p.stem for p in reports_dir.glob("*.json")), reverse=True)
    kept_daily_dates = all_daily_dates[:KEEP_DAILY_DATES]
    removed_cnt = _prune_old_daily_files(DATA_DIR, set(kept_daily_dates))
    if removed_cnt:
        print(f"[sync] Pruned {removed_cnt} old daily asset files beyond latest {KEEP_DAILY_DATES} dates.")

    latest_pub_date = max(
        [d for d in [history_latest_pub] + kept_daily_dates + fetched_dates if d],
        default="",
    )

    outputs = hist.write_all_static_history_outputs(
        data_dir=DATA_DIR,
        records=combined,
        fx_to_hkd=fx_to_hkd,
        fx_updated_at=fx_updated_at,
        latest_publish_date=latest_pub_date,
        change_lookback_days=CHANGE_LOOKBACK_DAYS,
        stock_ids=stock_ids,
    )
    hi = outputs["history_index"]

    meta = {
        "dates": kept_daily_dates,
        "latest": kept_daily_dates[0] if kept_daily_dates else latest_pub_date,
        "hkt_today": today.isoformat(),
        "updated_at_hkt": hist.now_hkt_str(),
        "history_latest_trading_date": hi["max_trading_date"],
        "total_records_since_2024": hi["total_records"],
        "total_companies_since_2024": hi["total_companies"],
    }
    (DATA_DIR / "dates.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    if not skip_financials:
        _run_optional_financials_incremental()

    if mirror_docs:
        _mirror_public_to_docs()

    print(
        f"[sync] Done: fetched={len(fetched_dates)}, daily_kept={len(kept_daily_dates)}, "
        f"history_records={hi['total_records']}, companies={hi['total_companies']}, "
        f"trading_span={hi['min_trading_date']}..{hi['max_trading_date']}"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Incremental HKEX buyback static data sync")
    parser.add_argument("--skip-financials", action="store_true", help="Skip optional build_financials_5y.py --incremental")
    parser.add_argument("--no-docs", action="store_true", help="Skip mirroring pwa/public/ -> docs/")
    parser.add_argument("--recompute-only", action="store_true", help="Recompute summary/changes from existing shards without hitting HKEX")
    args = parser.parse_args()
    main(
        skip_financials=args.skip_financials,
        mirror_docs=not args.no_docs,
        recompute_only=args.recompute_only,
    )
