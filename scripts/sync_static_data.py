#!/usr/bin/env python3
"""Pre-fetch recent HKEX daily share buyback reports into static JSON/XLSX/XLS assets
and mirror pwa/public into docs/ for zero-backend GitHub Pages hosting."""

from __future__ import annotations

import json
import shutil
import sys
from datetime import datetime, timezone, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BACKEND_DIR = ROOT / "pwa" / "backend"
PUBLIC_DIR = ROOT / "pwa" / "public"
DOCS_DIR = ROOT / "docs"

sys.path.insert(0, str(BACKEND_DIR))
import buyback_engine as eng  # noqa: E402


def main(limit: int = 10) -> None:
    data_dir = PUBLIC_DIR / "data"
    reports_dir = data_dir / "reports"
    xlsx_dir = data_dir / "xlsx"
    xls_dir = data_dir / "xls"
    for d in (reports_dir, xlsx_dir, xls_dir):
        d.mkdir(parents=True, exist_ok=True)

    dates = eng.find_available_publish_dates(limit=limit)
    if not dates:
        raise RuntimeError("No HKEX buyback publish dates found.")

    synced_dates = []
    for pub_date in dates:
        print(f"[sync] Fetching HKEX buyback report for {pub_date} ...")
        report = eng.fetch_and_analyze_report(pub_date)
        api_dict = report.to_api_dict()
        (reports_dir / f"{pub_date}.json").write_text(
            json.dumps(api_dict, ensure_ascii=False, separators=(",", ":")),
            encoding="utf-8",
        )
        xlsx_bytes = eng.export_analysis_xlsx(report, price_decimals=2)
        (xlsx_dir / f"{pub_date}.xlsx").write_bytes(xlsx_bytes)
        (xls_dir / f"{pub_date}.xls").write_bytes(report.raw_bytes)
        synced_dates.append(pub_date)

    hkt = timezone(timedelta(hours=8))
    meta = {
        "dates": synced_dates,
        "latest": synced_dates[0],
        "hkt_today": eng.hkt_today().isoformat(),
        "updated_at_hkt": datetime.now(hkt).strftime("%Y-%m-%d %H:%M:%S HKT"),
    }
    (data_dir / "dates.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    # Sync pwa/public -> docs/ for GitHub Pages
    if DOCS_DIR.exists():
        shutil.rmtree(DOCS_DIR)
    shutil.copytree(PUBLIC_DIR, DOCS_DIR)
    (DOCS_DIR / ".nojekyll").write_text("", encoding="utf-8")
    print(f"[sync] Completed {len(synced_dates)} dates -> pwa/public/data & docs/")


if __name__ == "__main__":
    main()
