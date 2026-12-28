#!/usr/bin/env python3
"""
One-shot / resumable backfill of HKEX Main Board Share Repurchase Reports
from 2024-01-01 through HKT today.

Caches raw official .xls files strictly in /tmp/hkex_xls_cache/ (never in repo).
Outputs:
  - /tmp/hkex_codes_2024_present.json
  - /tmp/hkex_buybacks_2024_present.sqlite
  - pwa/public/data/history_index.json
  - pwa/public/data/history_{year}.json (dynamic per year)
  - pwa/public/data/companies_summary.json
  - pwa/public/data/daily_changes.json
  - pwa/public/data/{reports,xlsx,xls}/ (ensuring latest 30 publish dates)
  - pwa/public/data/dates.json

Uses ONLY Python 3.12 stdlib + openpyxl + xlrd.
"""

from __future__ import annotations

import json
import sys
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
BACKEND_DIR = ROOT / "pwa" / "backend"
DATA_DIR = ROOT / "pwa" / "public" / "data"
CACHE_DIR = Path("/tmp/hkex_xls_cache")
SQLITE_PATH = Path("/tmp/hkex_buybacks_2024_present.sqlite")
CODES_OUT_PATH = Path("/tmp/hkex_codes_2024_present.json")

sys.path.insert(0, str(BACKEND_DIR))
import buyback_engine as eng  # noqa: E402
import history_engine as hist  # noqa: E402

START_DATE = date(2024, 1, 1)
KEEP_DAILY_DATES = 30
OLE2_MAGIC = b"\xd0\xcf\x11\xe0\xa1\xb1\x1a\xe1"
EASTMONEY_DC_URL = "https://datacenter.eastmoney.com/securities/api/data/v1/get"


def iter_weekdays(start: date, end: date) -> List[date]:
    days: List[date] = []
    cur = start
    while cur <= end:
        if cur.weekday() < 5:
            days.append(cur)
        cur += timedelta(days=1)
    return days


def fetch_stock_names_official() -> Tuple[Dict[str, str], Dict[str, int]]:
    """Load HKEX official Traditional Chinese names & numeric stock IDs from activestock JSON + ListOfSecurities XLSX."""
    cache = eng.StockNameCache(ttl_seconds=0)
    names = dict(cache.get_names(force_refresh=True))
    stock_ids = cache.get_stock_ids(force_refresh=False)
    print(f"[names] activestock_sehk_c.json loaded {len(names)} codes, {len(stock_ids)} stock_ids")
    # Force-load ListOfSecurities_c.xlsx to maximize coverage (including ETFs/REITs/recent changes)
    cache.fill_missing_from_official_xlsx(["__FORCE__"])
    merged = dict(cache._names)
    print(f"[names] after ListOfSecurities_c.xlsx merge: {len(merged)} codes")
    return merged, stock_ids


def fetch_eastmoney_names_fallback(missing_codes: List[str]) -> Dict[str, str]:
    """Fallback lookup via EastMoney RPT_HKF10_INFO_SECURITYINFO for remaining delisted codes."""
    if not missing_codes:
        return {}
    found: Dict[str, str] = {}
    batch_size = 30
    for i in range(0, len(missing_codes), batch_size):
        batch = missing_codes[i : i + batch_size]
        secucodes = ",".join(f'"{c}.HK"' for c in batch)
        params = urlencode(
            {
                "reportName": "RPT_HKF10_INFO_SECURITYINFO",
                "columns": "SECUCODE,SECURITY_CODE,SECURITY_NAME_ABBR",
                "filter": f"(SECUCODE in ({secucodes}))",
                "pageNumber": 1,
                "pageSize": 100,
                "source": "F10",
                "client": "PC",
            }
        )
        url = f"{EASTMONEY_DC_URL}?{params}"
        try:
            req = Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urlopen(req, timeout=15) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
            rows = (payload.get("result") or {}).get("data") or []
            for row in rows:
                code = str(row.get("SECURITY_CODE") or "").strip().zfill(5)
                abbr = str(row.get("SECURITY_NAME_ABBR") or "").strip()
                if code and abbr:
                    found[code] = hist.DELISTED_NAME_OVERRIDES_ZH.get(code, hist.to_hk_traditional(abbr))
        except Exception as exc:
            print(f"[names] EastMoney fallback batch error: {exc}")
        time.sleep(0.15)
    return found


def download_one_xls(pub_date: date, cache_dir: Path, max_retries: int = 3) -> Tuple[str, str, Optional[Path]]:
    """
    Download one SRRPT{yyyymmdd}.xls into cache_dir.
    Returns (pub_date_iso, status, path_or_none) where status in {'cached','downloaded','404','error'}.
    """
    iso = pub_date.isoformat()
    yyyymmdd = pub_date.strftime("%Y%m%d")
    out_path = cache_dir / f"SRRPT{yyyymmdd}.xls"
    if out_path.exists() and out_path.stat().st_size > 1024:
        return (iso, "cached", out_path)

    url = eng.build_report_url(pub_date)
    for attempt in range(max_retries):
        try:
            req = Request(url, headers={"User-Agent": eng.USER_AGENT})
            with urlopen(req, timeout=20) as resp:
                if resp.status == 200:
                    data = resp.read()
                    if data[:8] == OLE2_MAGIC or len(data) > 2048:
                        out_path.write_bytes(data)
                        return (iso, "downloaded", out_path)
                    # Might be an unexpected HTML page
                    return (iso, "404", None)
        except HTTPError as exc:
            if exc.code == 404:
                return (iso, "404", None)
            if exc.code in (429, 500, 502, 503, 504):
                time.sleep(0.6 * (2 ** attempt))
                continue
            return (iso, f"http_{exc.code}", None)
        except (URLError, TimeoutError, OSError):
            time.sleep(0.6 * (2 ** attempt))
            continue
    return (iso, "error", None)


def main() -> None:
    t_start = time.time()
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    today = eng.hkt_today()
    weekdays = iter_weekdays(START_DATE, today)
    print(f"[backfill] Scanning {len(weekdays)} weekdays from {START_DATE} to {today} ...")

    # Also seed local cache from existing repo xls/ files if present so we avoid re-downloading
    repo_xls_dir = DATA_DIR / "xls"
    seeded = 0
    if repo_xls_dir.exists():
        for xp in repo_xls_dir.glob("*.xls"):
            iso = xp.stem
            if len(iso) == 10 and iso[4] == "-" and iso[7] == "-":
                dest = CACHE_DIR / f"SRRPT{iso.replace('-', '')}.xls"
                if not dest.exists():
                    dest.write_bytes(xp.read_bytes())
                    seeded += 1
    if seeded:
        print(f"[backfill] Seeded {seeded} files from repo pwa/public/data/xls/")

    # Step 1: Load FX and official HKEX Traditional Chinese names
    fx_to_hkd, fx_updated_at = hist.fetch_fx_to_hkd()
    print(f"[fx] Rates to HKD ({fx_updated_at}): {fx_to_hkd}")
    stock_names, stock_ids = fetch_stock_names_official()

    # Step 2: Download missing XLS files with ThreadPoolExecutor(10)
    missing_marker_path = CACHE_DIR / ".not_found_404.json"
    known_404: set[str] = set()
    if missing_marker_path.exists():
        try:
            known_404 = set(json.loads(missing_marker_path.read_text(encoding="utf-8")))
        except Exception:
            known_404 = set()

    # Always re-check dates within last 7 days even if previously 404 (in case newly published)
    recent_recheck_cutoff = (today - timedelta(days=7)).isoformat()
    to_fetch = [d for d in weekdays if d.isoformat() not in known_404 or d.isoformat() >= recent_recheck_cutoff]

    stats = {"cached": 0, "downloaded": 0, "404": 0, "error": 0}
    xls_paths: Dict[str, Path] = {}
    error_dates: List[str] = []

    with ThreadPoolExecutor(max_workers=10) as ex:
        futs = {ex.submit(download_one_xls, d, CACHE_DIR): d for d in to_fetch}
        done_cnt = 0
        for fut in as_completed(futs):
            iso, status, path = fut.result()
            done_cnt += 1
            if status in stats:
                stats[status] += 1
            else:
                stats["error"] += 1
            if path is not None:
                xls_paths[iso] = path
            elif status == "404":
                if iso < recent_recheck_cutoff:
                    known_404.add(iso)
            else:
                error_dates.append(f"{iso}:{status}")
            if done_cnt % 150 == 0 or done_cnt == len(to_fetch):
                print(
                    f"[download] {done_cnt}/{len(to_fetch)} "
                    f"(cached={stats['cached']}, dl={stats['downloaded']}, 404={stats['404']}, err={stats['error']})"
                )

    missing_marker_path.write_text(json.dumps(sorted(known_404)), encoding="utf-8")
    if error_dates:
        print(f"[download] WARNING: {len(error_dates)} errors: {error_dates[:20]}")

    # Step 3: Parse every cached XLS offline
    sorted_pub_dates = sorted(xls_paths.keys())
    raw_records: List[Dict[str, Any]] = []
    reports_meta: List[Dict[str, Any]] = []
    parsed_reports_by_pub: Dict[str, eng.BuybackReportResult] = {}
    holiday_blank_dates: List[str] = []
    parse_errors: List[str] = []
    legacy_11_count = 0

    for pub_date in sorted_pub_dates:
        p = xls_paths[pub_date]
        raw_bytes = p.read_bytes()
        url = eng.build_report_url(pub_date)
        try:
            rep = eng.parse_official_xls(
                raw_bytes=raw_bytes,
                publish_date=pub_date,
                source_url=url,
                stock_names=stock_names,
                allow_network_fallback=False,
            )
        except ValueError as exc:
            # Blank HK public holiday / no buyback report
            holiday_blank_dates.append(pub_date)
            continue
        except Exception as exc:
            parse_errors.append(f"{pub_date}: {exc}")
            continue

        if pub_date < "2024-06-11":
            legacy_11_count += 1

        kept_ge_2024 = 0
        for rec in rep.all_records:
            d = rec.to_dict()
            d["publish_date"] = pub_date
            raw_records.append(d)
            if d["trading_date"] >= hist.MIN_TRADING_DATE:
                kept_ge_2024 += 1

        reports_meta.append(
            {
                "publish_date": pub_date,
                "target_trading_date": rep.target_trading_date,
                "source_url": url,
                "sha256": rep.sha256,
                "file_size_bytes": len(raw_bytes),
                "total_official_rows": len(rep.all_records),
                "kept_rows_ge_2024": kept_ge_2024,
            }
        )
        # Keep recent reports in memory to ensure latest 30 publish dates exist on disk
        parsed_reports_by_pub[pub_date] = rep

    print(
        f"[parse] Parsed {len(reports_meta)} non-empty reports "
        f"(legacy_pre_0611={legacy_11_count}, holiday/blank={len(holiday_blank_dates)}, errors={len(parse_errors)})"
    )
    if parse_errors:
        print(f"[parse] ERRORS: {parse_errors[:20]}")

    # Step 4: Merge, filter >= 2024-01-01, deduplicate
    records = hist.merge_and_dedup_records(raw_records, min_trading_date=hist.MIN_TRADING_DATE)
    print(f"[merge] Raw rows={len(raw_records)} -> deduped (>=2024-01-01) rows={len(records)}")

    # Check missing Traditional Chinese names & run EastMoney fallback ONLY for remaining codes
    missing_zh_codes = sorted({r["code"] for r in records if not r.get("name_matched")})
    print(f"[names] Missing HKEX official ZH names before fallback: {len(missing_zh_codes)}")
    if missing_zh_codes:
        em_names = fetch_eastmoney_names_fallback(missing_zh_codes)
        print(f"[names] EastMoney fallback resolved {len(em_names)}/{len(missing_zh_codes)} codes")
        if em_names:
            merged_names = dict(stock_names)
            merged_names.update(em_names)
            hist.apply_stock_names(records, merged_names)
            stock_names = merged_names
        still_missing = sorted({r["code"] for r in records if not r.get("name_matched")})
        print(f"[names] Still missing ZH after fallback: {len(still_missing)} -> {still_missing[:30]}")
    else:
        still_missing = []

    all_trading_dates = sorted({r["trading_date"] for r in records})
    hk_trading_dates = hist._compute_hk_trading_dates(records)
    latest_publish_date = reports_meta[-1]["publish_date"] if reports_meta else ""

    live_prices_hkd = hist._load_live_prices_from_financials(DATA_DIR)
    # Step 5: Compute companies_summary early and IMMEDIATELY write /tmp/hkex_codes_2024_present.json
    # so @data-financials can start full 5Y extraction right away!
    companies_summary = hist.build_companies_summary(
        records=records,
        all_trading_dates=all_trading_dates,
        fx_to_hkd=fx_to_hkd,
        latest_publish_date=latest_publish_date,
        hk_trading_dates=hk_trading_dates,
        stock_ids=stock_ids,
        live_prices_hkd=live_prices_hkd,
    )
    codes_payload = {
        "as_of_trading_date": companies_summary["as_of_trading_date"],
        "as_of_publish_date": latest_publish_date,
        "total_codes": len(companies_summary["companies"]),
        "fx_to_hkd": fx_to_hkd,
        "updated_at_hkt": companies_summary["updated_at_hkt"],
        "codes": [
            {
                "code": c["code"],
                "name_zh": c["name_zh"],
                "company_en": c["company_en"],
                "amount_ttm_hkd": c["amount_ttm_hkd"],
                "amount_all_hkd": c["amount_all_hkd"],
                "last_date": c["last_date"],
                "is_active_hkex": c.get("is_active_hkex", True),
            }
            for c in companies_summary["companies"]
        ],
    }
    CODES_OUT_PATH.write_text(
        json.dumps(codes_payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    print(f"[codes] WROTE {CODES_OUT_PATH} ({codes_payload['total_codes']} unique codes, {CODES_OUT_PATH.stat().st_size} bytes)")

    # Step 6: Write static history shards, index, companies_summary, daily_changes
    outputs = hist.write_all_static_history_outputs(
        data_dir=DATA_DIR,
        records=records,
        fx_to_hkd=fx_to_hkd,
        fx_updated_at=fx_updated_at,
        latest_publish_date=latest_publish_date,
        change_lookback_days=30,
        stock_ids=stock_ids,
    )

    # Step 7: Ensure latest 30 publish dates exist in pwa/public/data/{reports,xlsx,xls}/
    reports_dir = DATA_DIR / "reports"
    xlsx_dir = DATA_DIR / "xlsx"
    xls_dir = DATA_DIR / "xls"
    for d in (reports_dir, xlsx_dir, xls_dir):
        d.mkdir(parents=True, exist_ok=True)

    # Re-apply upgraded stock names & overrides to latest 30 reports and write missing/updated daily assets
    latest_30_pub = [m["publish_date"] for m in reports_meta[-KEEP_DAILY_DATES:]]
    generated_daily = 0
    for pub_date in latest_30_pub:
        r_json = reports_dir / f"{pub_date}.json"
        r_xlsx = xlsx_dir / f"{pub_date}.xlsx"
        r_xls = xls_dir / f"{pub_date}.xls"
        rep = parsed_reports_by_pub[pub_date]
        name_changed = False
        for rec in rep.all_records:
            if rec.code in hist.DELISTED_NAME_OVERRIDES_ZH:
                ov = hist.DELISTED_NAME_OVERRIDES_ZH[rec.code]
                if rec.name_zh != ov:
                    rec.name_zh = ov
                    rec.name_matched = True
                    name_changed = True
            elif not rec.name_matched and rec.code in stock_names:
                rec.name_zh = stock_names[rec.code]
                rec.name_matched = True
                name_changed = True
        if r_json.exists() and r_xlsx.exists() and r_xls.exists() and not name_changed:
            continue
        if not r_json.exists() or name_changed:
            r_json.write_text(
                json.dumps(rep.to_api_dict(), ensure_ascii=False, separators=(",", ":")),
                encoding="utf-8",
            )
        if not r_xlsx.exists() or name_changed:
            r_xlsx.write_bytes(eng.export_analysis_xlsx(rep, price_decimals=2))
        if not r_xls.exists():
            r_xls.write_bytes(rep.raw_bytes)
        generated_daily += 1
    print(f"[daily] Ensured latest {len(latest_30_pub)} publish dates (newly written={generated_daily})")

    # Update dates.json preserving all existing daily JSON dates on disk (newest first)
    all_daily_dates_on_disk = sorted((p.stem for p in reports_dir.glob("*.json")), reverse=True)
    dates_meta = {
        "dates": all_daily_dates_on_disk,
        "latest": all_daily_dates_on_disk[0] if all_daily_dates_on_disk else latest_publish_date,
        "hkt_today": today.isoformat(),
        "updated_at_hkt": hist.now_hkt_str(),
        "history_latest_trading_date": hk_trading_dates[-1] if hk_trading_dates else "",
        "total_records_since_2024": len(records),
        "total_companies_since_2024": companies_summary["total_companies"],
    }
    (DATA_DIR / "dates.json").write_text(
        json.dumps(dates_meta, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    # Step 8: Write SQLite database to /tmp/hkex_buybacks_2024_present.sqlite
    a_share_rows = sum(1 for r in records if hist._is_a_share_sec(r.get("sec_type", "")))
    sync_meta = {
        "schema_version": 1,
        "min_trading_date": hk_trading_dates[0] if hk_trading_dates else "",
        "max_trading_date": hk_trading_dates[-1] if hk_trading_dates else "",
        "latest_publish_date": latest_publish_date,
        "total_reports": len(reports_meta),
        "total_records": len(records),
        "total_companies": companies_summary["total_companies"],
        "total_trading_dates": len(hk_trading_dates),
        "total_all_market_dates": len(all_trading_dates),
        "missing_zh_codes_count": len(still_missing),
        "a_share_rows": a_share_rows,
        "holiday_blank_files": len(holiday_blank_dates),
        "fx_to_hkd": fx_to_hkd,
        "fx_updated_at": fx_updated_at,
        "updated_at_hkt": hist.now_hkt_str(),
    }
    hist.write_sqlite_db(
        db_path=SQLITE_PATH,
        reports_meta=reports_meta,
        records=records,
        companies_summary=outputs["companies_summary"],
        sync_meta=sync_meta,
    )

    # Print final summary
    elapsed = time.time() - t_start
    print("\n===== BACKFILL SUMMARY =====")
    print(f"Elapsed: {elapsed:.1f}s")
    print(f"Date span (HK trading): {sync_meta['min_trading_date']} -> {sync_meta['max_trading_date']} ({sync_meta['total_trading_dates']} HK dates / {sync_meta['total_all_market_dates']} all-market dates)")
    print(f"Reports parsed: {sync_meta['total_reports']} (holiday blanks skipped: {len(holiday_blank_dates)}, parse errors: {len(parse_errors)})")
    print(f"Total deduped records (>=2024-01-01): {sync_meta['total_records']} (A-share rows: {a_share_rows})")
    print(f"Unique companies: {sync_meta['total_companies']} (missing ZH names: {len(still_missing)})")
    print(f"SQLite: {SQLITE_PATH} ({SQLITE_PATH.stat().st_size / (1024 * 1024):.2f} MB)")
    for fname in ["history_index.json", "companies_summary.json", "daily_changes.json"] + [s["file"] for s in outputs["shards_meta"]]:
        fpath = DATA_DIR / fname
        print(f"  {fname}: {fpath.stat().st_size / (1024 * 1024):.3f} MB ({fpath.stat().st_size} bytes)")
    dc_latest = outputs["daily_changes"]["by_date"].get(hk_trading_dates[-1], {}).get("summary", {})
    print(f"Latest day ({hk_trading_dates[-1]}) buckets: {dc_latest}")
    print(f"Latest publish dates kept in dates.json: {len(all_daily_dates_on_disk)} ({all_daily_dates_on_disk[-1]} .. {all_daily_dates_on_disk[0]})")


if __name__ == "__main__":
    main()
