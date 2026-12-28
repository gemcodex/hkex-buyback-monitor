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


def _check_swift_balanced_delimiters(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    i = 0
    n = len(text)
    stack: list[str] = []
    pairs = {"{": "}", "(": ")"}
    closers = {"}": "{", ")": "("}
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        # Line comment
        if ch == "/" and nxt == "/":
            i += 2
            while i < n and text[i] != "\n":
                i += 1
            continue
        # Block comment (supports nesting in Swift)
        if ch == "/" and nxt == "*":
            depth = 1
            i += 2
            while i < n and depth > 0:
                if text[i] == "/" and i + 1 < n and text[i + 1] == "*":
                    depth += 1
                    i += 2
                elif text[i] == "*" and i + 1 < n and text[i + 1] == "/":
                    depth -= 1
                    i += 2
                else:
                    i += 1
            continue
        # Triple-quoted string
        if text[i : i + 3] == '"""':
            i += 3
            while i < n and text[i : i + 3] != '"""':
                if text[i] == "\\":
                    i += 2
                else:
                    i += 1
            i += 3
            continue
        # Normal string literal (handle escaped quotes and nested \( ... ) interpolation)
        if ch == '"':
            i += 1
            while i < n:
                if text[i] == "\\":
                    if i + 1 < n and text[i + 1] == "(":
                        # Parse balanced interpolation expression
                        i += 2
                        interp_depth = 1
                        while i < n and interp_depth > 0:
                            ic = text[i]
                            if ic == '"':
                                i += 1
                                while i < n and text[i] != '"':
                                    i += 2 if text[i] == "\\" else 1
                                i += 1
                                continue
                            if ic == "(":
                                interp_depth += 1
                            elif ic == ")":
                                interp_depth -= 1
                            i += 1
                        continue
                    i += 2
                    continue
                if text[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        if ch in pairs:
            stack.append(ch)
        elif ch in closers:
            assert stack and stack[-1] == closers[ch], f"Unbalanced {ch!r} in {path} near index {i}"
            stack.pop()
        i += 1
    assert not stack, f"Unclosed delimiters {stack} in {path}"


def test_v21_data_and_ui_invariants() -> None:
    idx = json.loads((DATA_DIR / "history_index.json").read_text(encoding="utf-8"))
    assert idx.get("schema_version", 0) >= 2, idx.get("schema_version")
    pulse = idx.get("market_pulse") or {}
    assert len(pulse.get("yearly_totals", [])) >= 3, pulse.get("yearly_totals")
    assert len(pulse.get("monthly_totals", [])) >= 30, len(pulse.get("monthly_totals", []))
    assert len(pulse.get("top_2026", [])) >= 10
    assert len(pulse.get("top_all", [])) >= 10
    assert "amount_hkd" in pulse["yearly_totals"][0] and "trading_days" in pulse["yearly_totals"][0]
    assert "amount_hkd" in pulse["monthly_totals"][0]
    app_js = (ROOT / "pwa" / "public" / "app.js").read_text(encoding="utf-8")
    assert "total_amount_hkd" not in app_js and "y.trading_dates" not in app_js

    comp_data = json.loads((DATA_DIR / "companies_summary.json").read_text(encoding="utf-8"))
    comps = {c["code"]: c for c in comp_data["companies"]}
    fin_data = json.loads((DATA_DIR / "financials_5y.json").read_text(encoding="utf-8"))
    fins = fin_data["companies"]

    expected_trad = {
        "00011": "恒生銀行",
        "06837": "海通證券",
        "09666": "金科服務",
        "09997": "康基醫療",
        "00489": "東風集團股份",
        "03326": "保發集團",
    }
    for code, expected in expected_trad.items():
        assert comps[code]["name_zh"] == expected, f"companies[{code}]={comps[code]['name_zh']}"
        if code in fins:
            assert fins[code]["name_zh"] == expected, f"fins[{code}]={fins[code]['name_zh']}"

    for a_code in ["03308", "01211"]:
        assert comps[a_code]["market_scope"] == "A_ONLY", f"{a_code}: {comps[a_code]['market_scope']}"
        assert comps[a_code]["hk_vwap_all_hkd"] is None
        assert comps[a_code]["hk_vwap_2026_hkd"] is None

    assert comps["02670"]["has_price_break"] is True
    assert comps["00883"]["hk_vwap_2026_hkd"] is None
    assert (comps["00883"]["hk_vwap_all_hkd"] or 0) > 15.0
    assert comps["00700"]["hkex_stock_id"] == 7609

    for c in comps.values():
        assert 0 <= c["days_5d"] <= 5, f"{c['code']} days_5d={c['days_5d']}"

    for shard_meta in idx["shards"]:
        shard = json.loads((DATA_DIR / shard_meta["file"]).read_text(encoding="utf-8"))
        for r in shard["rows"]:
            if r[4] is not None:
                assert r[5] is not None, f"Null low when high present: {r[:7]}"

    for reit_code in ["00823", "00435", "01426"]:
        assert fins[reit_code]["has_statements"] is False, reit_code
        assert fins[reit_code]["red_lines"] == [], f"{reit_code} red_lines={fins[reit_code]['red_lines']}"

    for code, f in fins.items():
        v = f.get("val") or {}
        if (v.get("ah_mcap_hkd") or 0) > 0:
            assert isinstance(v.get("buyback_yield_ttm"), (int, float)), f"{code} missing numeric buyback_yield_ttm"
            assert bool(f.get("curr_label")), f"{code} missing curr_label"

    bad_urls = ["srrpt.htm", "srrpt_c.htm", "default_c.htm", "www2.hkexnews"]
    scan_roots = [ROOT / "pwa" / "public", ROOT / "docs", ROOT / "ios", ROOT / "README.md"]
    for sr in scan_roots:
        files = [sr] if sr.is_file() else [p for p in sr.rglob("*") if p.is_file() and p.suffix in {".js", ".html", ".css", ".swift", ".md", ".json"}]
        for fp in files:
            txt = fp.read_text(encoding="utf-8", errors="ignore")
            for bu in bad_urls:
                assert bu not in txt, f"Broken HKEX URL {bu!r} in {fp}"
            if fp.suffix in {".md", ".html"}:
                assert not re.search(r"(?:HK\$|US\$|\$\d)", txt), f"Currency dollar sign in {fp}"

    qa_sheet = (ROOT / "ios" / "HKEXBuybackApp" / "Views" / "QASummarySheet.swift").read_text(encoding="utf-8")
    assert "3 分頁" in qa_sheet and "6 分頁" not in qa_sheet

    swift_files = sorted((ROOT / "ios" / "HKEXBuybackApp").rglob("*.swift"))
    assert len(swift_files) == 20, f"Expected 20 Swift files, got {len(swift_files)}"
    pbx = (ROOT / "ios" / "HKEXBuybackApp.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
    for sf in swift_files:
        assert sf.name in pbx, f"Unregistered Swift file: {sf.name}"
        _check_swift_balanced_delimiters(sf)

    # Byte-identical docs/ vs pwa/public/
    pub_root = ROOT / "pwa" / "public"
    docs_root = ROOT / "docs"
    for fp in pub_root.rglob("*"):
        if fp.is_file():
            rel = fp.relative_to(pub_root)
            mirror = docs_root / rel
            assert mirror.exists(), f"Missing docs mirror file: {rel}"
            assert fp.read_bytes() == mirror.read_bytes(), f"Mirror mismatch: {rel}"

    print("PASS v2.1 data, links, Swift balance/pbxproj (20 files), and docs/ byte-identity invariants")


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
    test_v21_data_and_ui_invariants()
    test_fastapi_endpoints()
    print("ALL PRO FEATURE TESTS PASSED!")
