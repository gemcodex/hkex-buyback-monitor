"""Comprehensive QA verification for HKEX Buyback Pro (2024-present + 5Y IFRS + Signals + iOS + PWA)."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = ROOT / "pwa" / "public" / "data"
DOCS_DATA_DIR = ROOT / "docs" / "data"

sys.path.insert(0, str(ROOT / "pwa" / "backend"))


def test_history_and_shards() -> None:
    idx = json.loads((DATA_DIR / "history_index.json").read_text(encoding="utf-8"))
    assert idx["min_trading_date"] == "2024-01-02", idx["min_trading_date"]
    assert idx["max_trading_date"] >= "2026-12-23", idx["max_trading_date"]
    assert idx["total_records"] >= 40000, idx["total_records"]
    assert idx["total_companies"] >= 600, idx["total_companies"]
    assert idx["total_trading_dates"] >= 700, idx["total_trading_dates"]

    total_shard_rows = 0
    seen_keys = set()
    for shard_meta in idx["shards"]:
        shard = json.loads((DATA_DIR / shard_meta["file"]).read_text(encoding="utf-8"))
        rows = shard["rows"]
        assert len(rows) == shard_meta["records"]
        total_shard_rows += len(rows)
        for r in rows:
            td = r[0]
            assert td >= "2024-01-01", f"Pre-2024 trading_date leaked: {td}"
            key = (r[2], td, r[13], r[8], r[3], round(float(r[6] or 0.0), 2))
            assert key not in seen_keys, f"Duplicate key in shard: {key}"
            seen_keys.add(key)

    assert total_shard_rows == idx["total_records"]
    print(f"PASS history shards: {total_shard_rows} records across {len(idx['shards'])} years")


def test_companies_and_signals() -> None:
    comp_data = json.loads((DATA_DIR / "companies_summary.json").read_text(encoding="utf-8"))
    companies = {c["code"]: c for c in comp_data["companies"]}
    assert len(companies) >= 600
    missing_zh = [c["code"] for c in companies.values() if not c.get("name_zh")]
    assert not missing_zh, f"Missing ZH names: {missing_zh[:5]}"
    assert companies["03939"]["vwap_all_hkd"] < 20.0, f"03939 outlier not cleaned: {companies['03939']}"
    assert "00700" in companies and companies["00700"]["amount_all_hkd"] > 1e10

    chg = json.loads((DATA_DIR / "daily_changes.json").read_text(encoding="utf-8"))
    latest_dt = chg["as_of_trading_date"]
    day = chg["by_date"][latest_dt]
    buckets = ["newly_initiated", "resumed", "continuing", "stopped_1d", "paused_regular"]
    sets = {b: {x["code"] for x in day[b]} for b in buckets}
    for i, b1 in enumerate(buckets):
        for b2 in buckets[i + 1 :]:
            overlap = sets[b1] & sets[b2]
            assert not overlap, f"Overlap between {b1} and {b2}: {overlap}"
    print(f"PASS companies ({len(companies)}) & disjoint 5-bucket signals on {latest_dt}")


def test_financials_5y() -> None:
    fin = json.loads((DATA_DIR / "financials_5y.json").read_text(encoding="utf-8"))
    comps = fin["companies"]
    assert len(comps) >= 590, len(comps)

    # Anchor currency, tax, and Strict FCF checks
    assert comps["00700"]["curr"] == "RMB"
    assert comps["00700"]["div_tax_rate"] == 0.0
    assert comps["00883"]["curr"] == "RMB"
    assert comps["00883"]["div_tax_rate"] == 0.1
    assert comps["00005"]["is_financial"] is True
    assert comps["01299"]["is_financial"] is True

    for code in ["00700", "00883", "01919", "01810"]:
        for row in comps[code].get("c", []):
            if "cfo" in row and "capex" in row and "strict_fcf" in row:
                diff = abs((row["cfo"] - row["capex"]) - row["strict_fcf"])
                assert diff <= 0.25, f"{code} {row['period']} FCF mismatch: {diff}"

    raw_txt = (DATA_DIR / "financials_5y.json").read_text(encoding="utf-8")
    assert "NaN" not in raw_txt and "Infinity" not in raw_txt
    print(f"PASS financials_5y: {len(comps)} companies, IFRS Strict FCF & tax verified")


def test_zero_dollar_signs_and_docs_parity() -> None:
    dollar_re = re.compile(r"(?:HK\$|US\$|\$\d)")
    for rel in [
        "docs/index.html",
        "docs/app.js",
        "docs/manifest.json",
        "pwa/public/index.html",
        "pwa/public/app.js",
    ]:
        txt = (ROOT / rel).read_text(encoding="utf-8")
        m = dollar_re.search(txt)
        assert not m, f"Currency dollar sign found in {rel}: {m.group(0)}"

    swift_dollar_re = re.compile(r'(?:HK\$|US\$|\$[1-9]\d+)')
    for sf in (ROOT / "ios" / "HKEXBuybackApp").rglob("*.swift"):
        txt = sf.read_text(encoding="utf-8")
        m = swift_dollar_re.search(txt)
        assert not m, f"Currency dollar sign found in {sf}: {m.group(0)}"

    for fn in ["history_index.json", "companies_summary.json", "daily_changes.json", "financials_5y.json", "dates.json"]:
        assert (DOCS_DATA_DIR / fn).exists(), f"Missing in docs/data: {fn}"

    pbx = (ROOT / "ios" / "HKEXBuybackApp.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
    for sf in (ROOT / "ios" / "HKEXBuybackApp").rglob("*.swift"):
        assert sf.name in pbx, f"Swift file not registered in project.pbxproj: {sf.name}"
    assert "HKEXBuybackPro.storekit" in pbx
    print("PASS zero currency dollar signs, docs/ mirror parity, and Xcode project integrity")


def test_fastapi_endpoints() -> None:
    from fastapi.testclient import TestClient
    import app as fastapi_app

    client = TestClient(fastapi_app.app)
    for ep in ["/api/history/index", "/api/history/2026", "/api/companies", "/api/changes", "/api/financials", "/api/qa-outliers"]:
        r = client.get(ep)
        assert r.status_code == 200, f"{ep} -> {r.status_code}"
    print("PASS FastAPI v2 endpoints (6/6 HTTP 200)")


if __name__ == "__main__":
    test_history_and_shards()
    test_companies_and_signals()
    test_financials_5y()
    test_zero_dollar_signs_and_docs_parity()
    test_fastapi_endpoints()
    print("ALL PRO FEATURE TESTS PASSED!")
