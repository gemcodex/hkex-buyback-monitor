#!/usr/bin/env python3
"""Build 5-year 3-statement IFRS financial & valuation dataset for HKEX buyback stocks.

Pure Python 3.12 standard library only (zero external dependencies) so GitHub Actions
can run it directly without extra pip packages.

Outputs:
    pwa/public/data/financials_5y.json

Usage:
    # Test on core 11 anchor stocks:
    python3 scripts/build_financials_5y.py --anchor-test --out /tmp/financials_anchor.json

    # Full build from /tmp/hkex_codes_2024_present.json:
    python3 scripts/build_financials_5y.py

    # Incremental daily refresh (fetch missing codes from EastMoney + refresh quotes for all):
    python3 scripts/build_financials_5y.py --incremental
"""

from __future__ import annotations

import argparse
import gzip
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_CODES_FILE = Path("/tmp/hkex_codes_2024_present.json")
FALLBACK_SUMMARY_FILE = ROOT / "pwa" / "public" / "data" / "companies_summary.json"
DEFAULT_OUT_FILE = ROOT / "pwa" / "public" / "data" / "financials_5y.json"

PROVENANCE_LABEL = "Tier-2 結構化財報數據（待核實港交所官方年報原件頁碼）"
UNIT_LABEL = "百萬元"

ANCHOR_CODES = [
    "00700", "00883", "00005", "00001", "01299",
    "02899", "01088", "01919", "03690", "09988", "01810",
]

ANCHOR_NAMES_ZH = {
    "00700": "騰訊控股",
    "00883": "中國海洋石油",
    "00005": "滙豐控股",
    "00001": "長和",
    "01299": "友邦保險",
    "02899": "紫金礦業",
    "01088": "中國神華",
    "01919": "中遠海控",
    "03690": "美團-W",
    "09988": "阿里巴巴-W",
    "01810": "小米集團-W",
}

DEFAULT_FX_TO_HKD: dict[str, float] = {
    "HKD": 1.0,
    "RMB": 1.085,
    "USD": 7.78,
    "GBP": 9.85,
    "EUR": 8.35,
}

EM_BASE = "https://datacenter.eastmoney.com/securities/api/data/v1/get"
TENCENT_QUOTE_BASE = "https://qt.gtimg.cn/q="
FX_API_URL = "https://open.er-api.com/v6/latest/HKD"

USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
)

ORG_TYPE_MAP = {
    "一般企业": "一般企業",
    "银行": "銀行",
    "保险": "保險",
    "证券": "證券",
    "一般企業": "一般企業",
    "銀行": "銀行",
    "保險": "保險",
    "證券": "證券",
}

SEC_TYPE_MAP = {
    "H股": "H股",
    "红筹股": "紅籌股",
    "紅籌股": "紅籌股",
    "非H股": "非H股",
}

FINANCIAL_ORGS = {"銀行", "保險", "證券"}

MIN_ANNUAL_DATE = "2021-01-01"
MIN_INTERIM_DATE = "2026-01-01"


def normalize_code(raw: Any) -> str:
    s = str(raw or "").strip().upper()
    if s.endswith(".HK"):
        s = s[:-3]
    if s.isdigit():
        return s.zfill(5)
    return s


def safe_float(val: Any) -> float | None:
    if val is None or val == "" or val == "--":
        return None
    try:
        v = float(val)
    except (TypeError, ValueError):
        return None
    if v != v or v == float("inf") or v == float("-inf"):
        return None
    return v


def to_millions(val: float | None, ndigits: int = 1) -> float | None:
    if val is None:
        return None
    return round(val / 1_000_000.0, ndigits)


def round_opt(val: float | None, ndigits: int = 2) -> float | None:
    if val is None:
        return None
    return round(val, ndigits)


def compact_dict(d: dict[str, Any]) -> dict[str, Any]:
    """Drop keys with None values to keep JSON compact."""
    return {k: v for k, v in d.items() if v is not None}


def http_get_bytes(url: str, timeout: int = 25, retries: int = 3) -> bytes:
    last_err: Exception | None = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read()
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, OSError) as exc:
            last_err = exc
            if attempt + 1 < retries:
                time.sleep(0.8 * (2 ** attempt))
    raise RuntimeError(f"GET failed after {retries} attempts: {url[:140]} ({last_err})")


def fetch_fx_to_hkd() -> tuple[dict[str, float], str]:
    """Fetch live FX rates expressed as HKD per 1 unit of foreign currency."""
    fx = dict(DEFAULT_FX_TO_HKD)
    try:
        raw = json.loads(http_get_bytes(FX_API_URL, timeout=15, retries=2).decode("utf-8"))
        rates = raw.get("rates") or {}
        if raw.get("result") == "success" and rates:
            for key, iso in (("RMB", "CNY"), ("USD", "USD"), ("GBP", "GBP"), ("EUR", "EUR")):
                r = safe_float(rates.get(iso))
                if r and r > 0:
                    fx[key] = round(1.0 / r, 6)
            return fx, f"open.er-api.com ({raw.get('time_last_update_utc', 'live')})"
    except Exception as exc:
        print(f"[fx] Live FX unavailable, using defaults: {exc}", file=sys.stderr)
    return fx, "fallback_defaults"


def chunked(seq: list[str], size: int) -> list[list[str]]:
    return [seq[i:i + size] for i in range(0, len(seq), size)]


def fetch_tencent_quotes(codes: list[str], batch_size: int = 50, workers: int = 6) -> dict[str, dict[str, Any]]:
    """Fetch live HKEX quotes from Tencent in batches of 50."""
    batches = chunked(codes, batch_size)
    out: dict[str, dict[str, Any]] = {}

    def _run(batch: list[str]) -> list[tuple[str, dict[str, Any]]]:
        url = TENCENT_QUOTE_BASE + ",".join(f"hk{c}" for c in batch)
        text = http_get_bytes(url, timeout=20, retries=3).decode("gbk", errors="replace")
        rows: list[tuple[str, dict[str, Any]]] = []
        for line in text.strip().splitlines():
            if "~" not in line:
                continue
            parts = line.split("~")
            if len(parts) < 71:
                continue
            code = normalize_code(parts[2])
            if not code:
                continue
            price = safe_float(parts[3])
            prev_close = safe_float(parts[4])
            quote_time = parts[30].strip() if len(parts) > 30 else ""
            change_pct = safe_float(parts[32])
            pe_static = safe_float(parts[39])
            hk_mc_yi = safe_float(parts[44])
            ah_mc_yi = safe_float(parts[45])
            div_yield = safe_float(parts[47])
            pe_ttm = safe_float(parts[57])
            pb = safe_float(parts[58])
            total_shares = safe_float(parts[69])
            hk_shares = safe_float(parts[70])
            name_raw = parts[1].strip() if len(parts) > 1 else ""
            rows.append((code, {
                "name_qt": name_raw,
                "price_hkd": price if (price and price > 0) else None,
                "prev_close": prev_close if (prev_close and prev_close > 0) else None,
                "quote_time": quote_time,
                "change_pct": change_pct,
                "pe_static": pe_static,
                "hk_mcap_hkd": (hk_mc_yi * 1e8) if (hk_mc_yi and hk_mc_yi > 0) else None,
                "ah_mcap_hkd": (ah_mc_yi * 1e8) if (ah_mc_yi and ah_mc_yi > 0) else None,
                "div_yield_ttm_pct": div_yield if (div_yield is not None and div_yield >= 0) else None,
                "pe_ttm": pe_ttm,
                "pb": pb,
                "total_issued_shares": total_shares if (total_shares and total_shares > 0) else None,
                "hk_issued_shares": hk_shares if (hk_shares and hk_shares > 0) else None,
            }))
        return rows

    with ThreadPoolExecutor(max_workers=workers) as ex:
        futs = [ex.submit(_run, b) for b in batches]
        for fut in as_completed(futs):
            try:
                for code, q in fut.result():
                    out[code] = q
            except Exception as exc:
                print(f"[quote] Batch failed: {exc}", file=sys.stderr)
    return out


def em_query_all(
    report_name: str,
    flt: str,
    columns: str = "ALL",
    page_size: int = 500,
    max_pages: int = 30,
) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    page = 1
    while page <= max_pages:
        params = {
            "reportName": report_name,
            "columns": columns,
            "filter": flt,
            "pageNumber": str(page),
            "pageSize": str(page_size),
            "source": "F10",
            "client": "PC",
        }
        url = f"{EM_BASE}?{urllib.parse.urlencode(params)}"
        payload = json.loads(http_get_bytes(url, timeout=25, retries=3).decode("utf-8"))
        if not payload.get("success"):
            code = payload.get("code")
            # Code 9201 = no data matched filter
            if code in (9201, "9201"):
                break
            raise RuntimeError(f"EM error {report_name} code={code} msg={payload.get('message')}")
        res = payload.get("result") or {}
        batch_rows = res.get("data") or []
        rows.extend(batch_rows)
        pages = int(res.get("pages") or 1)
        if page >= pages or not batch_rows:
            break
        page += 1
    return rows


def em_fetch_batched(
    report_name: str,
    codes: list[str],
    extra_filter: str,
    columns: str,
    batch_size: int,
    workers: int = 6,
) -> list[dict[str, Any]]:
    if not codes:
        return []
    batches = chunked(codes, batch_size)
    all_rows: list[dict[str, Any]] = []

    def _run(batch: list[str]) -> list[dict[str, Any]]:
        secu_list = ",".join(f'"{c}.HK"' for c in batch)
        flt = f"(SECUCODE in ({secu_list})){extra_filter}"
        return em_query_all(report_name, flt, columns=columns, page_size=500, max_pages=40)

    failed_batches: list[list[str]] = []
    with ThreadPoolExecutor(max_workers=workers) as ex:
        fut_map = {ex.submit(_run, b): b for b in batches}
        for fut in as_completed(fut_map):
            batch = fut_map[fut]
            try:
                all_rows.extend(fut.result())
            except Exception as exc:
                print(f"[em] {report_name} batch ({len(batch)}) failed: {exc}", file=sys.stderr)
                failed_batches.append(batch)

    # Retry failed batches split into smaller chunks
    for batch in failed_batches:
        sub_size = max(1, len(batch) // 3)
        for sub in chunked(batch, sub_size):
            try:
                all_rows.extend(_run(sub))
            except Exception as exc:
                print(f"[em] {report_name} retry {sub[:3]}.. failed: {exc}", file=sys.stderr)
    return all_rows


def fetch_eastmoney_bundle(codes: list[str], workers: int = 6) -> dict[str, Any]:
    """Fetch security metadata, main indicators, and 3 statements for given codes."""
    if not codes:
        return {
            "sec_info": {},
            "main_ind": {},
            "income": {},
            "balance": {},
            "cashflow": {},
        }

    t0 = time.time()
    sec_cols = (
        "SECUCODE,SECURITY_CODE,SECURITY_NAME_ABBR,SECURITY_TYPE,"
        "ISIN_CODE,TRADE_UNIT,YEAR_SETTLE_DAY"
    )
    mi_cols = (
        "SECUCODE,SECURITY_CODE,SECURITY_NAME_ABBR,REPORT_DATE,DATE_TYPE_CODE,"
        "REPORT_TYPE,FISCAL_YEAR,ORG_TYPE,BASIC_EPS,DILUTED_EPS,EPS_TTM,BPS,"
        "OPERATE_INCOME,GROSS_PROFIT,HOLDER_PROFIT,GROSS_PROFIT_RATIO,"
        "NET_PROFIT_RATIO,ROE_AVG,OPERATE_INCOME_YOY,HOLDER_PROFIT_YOY,"
        "TOTAL_ASSETS,TOTAL_LIABILITIES,TOTAL_PARENT_EQUITY,ISSUED_COMMON_SHARES,"
        "TOTAL_MARKET_CAP,PE_TTM,PB_TTM,DPS_HKD,DIVIDEND_RATE,CURRENCY"
    )
    stmt_cols = (
        "SECUCODE,SECURITY_CODE,REPORT_DATE,DATE_TYPE_CODE,FISCAL_YEAR,"
        "STD_ITEM_NAME,AMOUNT"
    )

    print(f"[em] Fetching security info for {len(codes)} codes ...", flush=True)
    sec_rows = em_fetch_batched(
        "RPT_HKF10_INFO_SECURITYINFO", codes, "", sec_cols, batch_size=40, workers=workers
    )
    sec_info: dict[str, dict[str, Any]] = {}
    for r in sec_rows:
        c = normalize_code(r.get("SECURITY_CODE") or r.get("SECUCODE"))
        if c:
            sec_info[c] = r

    print(f"[em] Fetching main indicators (annual >=2021 + interim >=2026) ...", flush=True)
    mi_annual = em_fetch_batched(
        "RPT_HKF10_FN_MAININDICATOR",
        codes,
        f'(DATE_TYPE_CODE="001")(REPORT_DATE>=\'{MIN_ANNUAL_DATE}\')',
        mi_cols,
        batch_size=30,
        workers=workers,
    )
    mi_recent = em_fetch_batched(
        "RPT_HKF10_FN_MAININDICATOR",
        codes,
        f"(REPORT_DATE>='{MIN_INTERIM_DATE}')",
        mi_cols,
        batch_size=30,
        workers=workers,
    )
    main_ind: dict[str, dict[tuple[str, str], dict[str, Any]]] = {}
    for r in mi_annual + mi_recent:
        c = normalize_code(r.get("SECURITY_CODE") or r.get("SECUCODE"))
        rd = str(r.get("REPORT_DATE") or "")[:10]
        dt = str(r.get("DATE_TYPE_CODE") or "")
        if c and rd and dt:
            main_ind.setdefault(c, {})[(rd, dt)] = r

    def _collect_stmt(report_name: str, label: str) -> dict[str, dict[tuple[str, str, str], dict[str, float]]]:
        print(f"[em] Fetching {label} (annual >=2021 + 2026 interim) ...", flush=True)
        rows_a = em_fetch_batched(
            report_name,
            codes,
            f'(DATE_TYPE_CODE="001")(REPORT_DATE>=\'{MIN_ANNUAL_DATE}\')',
            stmt_cols,
            batch_size=10,
            workers=workers,
        )
        rows_i = em_fetch_batched(
            report_name,
            codes,
            f'(DATE_TYPE_CODE in ("002","003","004"))(REPORT_DATE>=\'{MIN_INTERIM_DATE}\')',
            stmt_cols,
            batch_size=20,
            workers=workers,
        )
        nested: dict[str, dict[tuple[str, str, str], dict[str, float]]] = {}
        for r in rows_a + rows_i:
            c = normalize_code(r.get("SECURITY_CODE") or r.get("SECUCODE"))
            rd = str(r.get("REPORT_DATE") or "")[:10]
            dt = str(r.get("DATE_TYPE_CODE") or "")
            fy = str(r.get("FISCAL_YEAR") or "")
            name = str(r.get("STD_ITEM_NAME") or "").strip()
            amt = safe_float(r.get("AMOUNT"))
            if c and rd and dt and name and amt is not None:
                nested.setdefault(c, {}).setdefault((rd, dt, fy), {})[name] = amt
        print(f"[em]   {label}: {len(rows_a)} annual + {len(rows_i)} interim rows ({len(nested)} codes)", flush=True)
        return nested

    income = _collect_stmt("RPT_HKF10_FN_INCOME_PC", "INCOME_PC")
    balance = _collect_stmt("RPT_HKF10_FN_BALANCE_PC", "BALANCE_PC")
    cashflow = _collect_stmt("RPT_HKF10_FN_CASHFLOW_PC", "CASHFLOW_PC")

    elapsed = time.time() - t0
    print(f"[em] Bundle done in {elapsed:.1f}s (sec={len(sec_info)}, mi={len(main_ind)})", flush=True)
    return {
        "sec_info": sec_info,
        "main_ind": main_ind,
        "income": income,
        "balance": balance,
        "cashflow": cashflow,
    }


def first_val(items: dict[str, float], names: tuple[str, ...]) -> float | None:
    for n in names:
        if n in items:
            return items[n]
    return None


def sum_present(items: dict[str, float], names: tuple[str, ...]) -> float | None:
    vals = [items[n] for n in names if n in items]
    if not vals:
        return None
    return sum(vals)


def period_label(report_date: str, date_type: str, fiscal_year: str) -> str:
    year = report_date[:4]
    if date_type == "001":
        return year
    if fiscal_year == "12-31":
        if date_type == "002":
            return f"{year}H1"
        if date_type == "004":
            return f"{year} 9M"
        if date_type == "003":
            return f"{year}Q1"
    return report_date[:7]


def select_periods(
    keys: list[tuple[str, str, str]],
    max_annual: int = 5,
) -> list[tuple[str, str, str]]:
    """Select latest up to 5 annual periods + latest newer interim period (2026+)."""
    annual_by_year: dict[str, tuple[str, str, str]] = {}
    interims: list[tuple[str, str, str]] = []
    for k in keys:
        rd, dt, fy = k
        if dt == "001":
            yr = rd[:4]
            if yr not in annual_by_year or rd > annual_by_year[yr][0]:
                annual_by_year[yr] = k
        elif dt in ("002", "003", "004") and rd >= MIN_INTERIM_DATE:
            interims.append(k)
    annuals = sorted(annual_by_year.values(), key=lambda x: x[0])[-max_annual:]
    latest_annual_date = annuals[-1][0] if annuals else ""
    newer_interims = [k for k in interims if k[0] > latest_annual_date]
    if newer_interims:
        # Prefer latest date; if tie, prefer 004 > 002 > 003
        dt_rank = {"004": 3, "002": 2, "003": 1}
        newest = max(newer_interims, key=lambda x: (x[0], dt_rank.get(x[1], 0)))
        return annuals + [newest]
    return annuals


def detect_table_currency(
    code: str,
    quote: dict[str, Any],
    latest_mi: dict[str, Any] | None,
    sec_info: dict[str, Any] | None,
    is_financial: bool,
    fx_to_hkd: dict[str, float],
) -> tuple[str, dict[str, float | None]]:
    """Detect the true currency of EastMoney F10 statement figures.

    Note: EastMoney's CURRENCY field always reports 'HKD' (the trading currency),
    even when statement values are actually reported/converted in RMB (CNY) or USD.
    We compare live Tencent (price / pb) and (price / pe_ttm) against EastMoney BPS / EPS_TTM.
    """
    price = quote.get("price_hkd")
    pb = quote.get("pb")
    pe_ttm = quote.get("pe_ttm")
    bps = safe_float(latest_mi.get("BPS")) if latest_mi else None
    eps_ttm = safe_float(latest_mi.get("EPS_TTM")) if latest_mi else None
    em_mcap = safe_float(latest_mi.get("TOTAL_MARKET_CAP")) if latest_mi else None
    em_pb = safe_float(latest_mi.get("PB_TTM")) if latest_mi else None
    em_eq = safe_float(latest_mi.get("TOTAL_PARENT_EQUITY")) if latest_mi else None

    fx_bps: float | None = None
    if price and price > 0 and pb and pb > 0.05 and bps and bps > 0:
        fx_bps = (price / pb) / bps

    fx_eps: float | None = None
    if price and price > 0 and pe_ttm and pe_ttm > 0.5 and eps_ttm and eps_ttm > 0:
        fx_eps = (price / pe_ttm) / eps_ttm

    em_fx: float | None = None
    if (not is_financial) and em_mcap and em_pb and em_pb > 0.05 and em_eq and em_eq > 0:
        em_fx = em_mcap / (em_pb * em_eq)

    isin = str((sec_info or {}).get("ISIN_CODE") or "").upper()
    raw_sec_type = str((sec_info or {}).get("SECURITY_TYPE") or "")

    # Dynamic RMB band stays accurate if CNY/HKD drifts in 2027 (currently ~1.17)
    rmb_live = fx_to_hkd.get("RMB", 1.085)
    rmb_lo = min(1.045, rmb_live * 0.90)
    rmb_hi = max(1.22, rmb_live * 1.08)
    usd_lo, usd_hi = 7.45, 8.15

    diag = {
        "fx_bps": round_opt(fx_bps, 4),
        "fx_eps": round_opt(fx_eps, 4),
        "em_fx": round_opt(em_fx, 4),
    }

    # Priority 1: Reliable fx_bps ratio (least affected by non-GAAP or trailing-period lag)
    if fx_bps is not None:
        if rmb_lo <= fx_bps <= rmb_hi:
            return "RMB", diag
        if usd_lo <= fx_bps <= usd_hi:
            return "USD", diag
        if 0.95 <= fx_bps <= 1.04:
            return "HKD", diag

    # Priority 2: H-share / CNE ISIN heuristic (unless fx_bps already proved HKD)
    if isin.startswith("CNE") or raw_sec_type == "H股":
        return "RMB", diag

    # Priority 3: fx_eps ratio
    if fx_eps is not None:
        if rmb_lo <= fx_eps <= rmb_hi:
            return "RMB", diag
        if usd_lo <= fx_eps <= usd_hi:
            return "USD", diag
        if 0.95 <= fx_eps <= 1.04:
            return "HKD", diag

    # Priority 4: EastMoney internal implied FX (non-financials, avoids AT1 distortion)
    if em_fx is not None:
        if rmb_lo <= em_fx <= rmb_hi:
            return "RMB", diag
        if usd_lo <= em_fx <= usd_hi:
            return "USD", diag
        if 0.95 <= em_fx <= 1.04:
            return "HKD", diag

    return "HKD", diag


def build_company_statements(
    code: str,
    mi_map: dict[tuple[str, str], dict[str, Any]],
    inc_map: dict[tuple[str, str, str], dict[str, float]],
    bal_map: dict[tuple[str, str, str], dict[str, float]],
    cf_map: dict[tuple[str, str, str], dict[str, float]],
    is_financial: bool,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, Any]], dict[str, Any]]:
    """Build compact income (i), balance (b), cashflow (c) arrays + raw latest stats."""
    all_keys_set = set(inc_map.keys()) | set(bal_map.keys()) | set(cf_map.keys())
    selected_keys = select_periods(list(all_keys_set), max_annual=5)

    # Also build quick lookup by (report_date, date_type) for main indicators
    income_rows: list[dict[str, Any]] = []
    balance_rows: list[dict[str, Any]] = []
    cashflow_rows: list[dict[str, Any]] = []

    raw_annual_fcf: list[float] = []
    raw_annual_np: list[float] = []
    latest_annual_op: float | None = None
    latest_annual_fcf: float | None = None
    latest_bal_raw: dict[str, float | None] = {}
    fy_end = "12-31"
    latest_period_date = ""

    for rd, dt, fy in selected_keys:
        if fy:
            fy_end = fy
        if rd > latest_period_date:
            latest_period_date = rd
        plabel = period_label(rd, dt, fy or fy_end)
        is_annual = (dt == "001")
        mi = mi_map.get((rd, dt)) or {}

        # Income statement
        inc = inc_map.get((rd, dt, fy))
        if inc is not None:
            rev = first_val(inc, ("营业额", "营运收入", "经营收入总额", "经营收入", "利息收入"))
            if rev is None:
                rev = safe_float(mi.get("OPERATE_INCOME"))
            gp = first_val(inc, ("毛利",))
            if gp is None and not is_financial:
                gp = safe_float(mi.get("GROSS_PROFIT"))
            op = first_val(inc, ("经营溢利",))
            fin_cost = None if is_financial else first_val(inc, ("融资成本",))
            pbt = first_val(inc, ("除税前溢利",))
            tax = first_val(inc, ("税项",))
            mi_pnl = first_val(inc, ("少数股东损益",))
            np_val = first_val(inc, ("股东应占溢利",))
            if np_val is None:
                np_val = safe_float(mi.get("HOLDER_PROFIT"))
            eps = first_val(inc, ("每股基本盈利",))
            if eps is None:
                eps = safe_float(mi.get("BASIC_EPS"))

            income_rows.append(compact_dict({
                "period": plabel,
                "rev": to_millions(rev),
                "gp": to_millions(gp),
                "op": to_millions(op),
                "fin_cost": to_millions(fin_cost),
                "pbt": to_millions(pbt),
                "tax": to_millions(tax),
                "mi_pnl": to_millions(mi_pnl),
                "np": to_millions(np_val),
                "eps": round_opt(eps, 3),
            }))

            if is_annual:
                if op is not None:
                    latest_annual_op = op
                if np_val is not None:
                    raw_annual_np.append(np_val)

        # Balance sheet
        bal = bal_map.get((rd, dt, fy))
        if bal is not None:
            if is_financial:
                cash = first_val(bal, ("库存现金及短期资金", "现金及现金等价物", "现金及等价物"))
            else:
                cash_eq = first_val(bal, ("现金及等价物", "现金及现金等价物"))
                st_dep = first_val(bal, ("短期存款",))
                cash = (cash_eq or 0.0) + (st_dep or 0.0) if (cash_eq is not None or st_dep is not None) else None

            liquid_inv = first_val(bal, ("指定以公允价值记账之金融资产(流动)", "短期投资", "交易性金融资产(流动)"))
            restricted_cash = first_val(bal, ("受限制存款及现金",))
            st_debt = first_val(bal, ("短期贷款", "银行贷款及透支"))
            lt_debt = first_val(bal, ("长期贷款", "长期银行贷款", "借款"))
            notes_debt = sum_present(bal, ("应付票据", "应付票据(非流动)"))
            lease_debt = sum_present(bal, ("融资租赁负债(流动)", "融资租赁负债(非流动)"))
            total_assets = first_val(bal, ("总资产",))
            total_liab = first_val(bal, ("总负债",))
            mi_eq = first_val(bal, ("少数股东权益", "非控股股东权益"))
            equity = first_val(bal, ("股东权益", "归属于母公司股东权益"))
            total_equity = first_val(bal, ("总权益", "股东权益合计"))

            strict_net_cash: float | None = None
            if (not is_financial) and cash is not None:
                strict_net_cash = cash - ((st_debt or 0.0) + (lt_debt or 0.0) + (lease_debt or 0.0))

            balance_rows.append(compact_dict({
                "period": plabel,
                "cash": to_millions(cash),
                "restricted_cash": to_millions(restricted_cash),
                "liquid_inv": to_millions(liquid_inv),
                "st_debt": to_millions(st_debt),
                "lt_debt": to_millions(lt_debt),
                "notes_debt": to_millions(notes_debt),
                "lease_debt": to_millions(lease_debt),
                "total_assets": to_millions(total_assets),
                "total_liab": to_millions(total_liab),
                "mi": to_millions(mi_eq),
                "equity": to_millions(equity),
                "total_equity": to_millions(total_equity),
                "strict_net_cash": to_millions(strict_net_cash),
            }))

            latest_bal_raw = {
                "cash": cash,
                "restricted_cash": restricted_cash,
                "st_debt": st_debt,
                "lt_debt": lt_debt,
                "lease_debt": lease_debt,
                "notes_debt": notes_debt,
                "total_assets": total_assets,
                "mi": mi_eq,
                "equity": equity,
                "total_equity": total_equity,
                "strict_net_cash": strict_net_cash,
            }

        # Cash flow statement
        cf = cf_map.get((rd, dt, fy))
        if cf is not None:
            cfo = first_val(cf, ("经营业务现金净额",))
            capex_ppe = first_val(cf, ("购建固定资产",))
            if capex_ppe is not None:
                capex = abs(capex_ppe)
            else:
                capex_intang = first_val(cf, ("购建无形资产及其他资产",))
                capex = abs(capex_intang) if capex_intang is not None else None
            cfi = first_val(cf, ("投资业务现金净额",))
            cff = first_val(cf, ("融资业务现金净额",))
            div_raw = first_val(cf, ("已付股息", "已付股息(融资)"))
            div_paid = abs(div_raw) if div_raw is not None else None

            strict_fcf: float | None = None
            if (not is_financial) and cfo is not None and capex is not None:
                strict_fcf = cfo - capex

            cashflow_rows.append(compact_dict({
                "period": plabel,
                "cfo": to_millions(cfo),
                "capex": to_millions(capex),
                "cfi": to_millions(cfi),
                "cff": to_millions(cff),
                "div_paid": to_millions(div_paid),
                "strict_fcf": to_millions(strict_fcf),
            }))

            if is_annual and strict_fcf is not None:
                latest_annual_fcf = strict_fcf
                raw_annual_fcf.append(strict_fcf)

    # Fallback: if no income rows at all, construct minimal annual rows from MAININDICATOR
    if not income_rows and mi_map:
        annual_mis = sorted(
            [r for (_, dt), r in mi_map.items() if dt == "001"],
            key=lambda x: str(x.get("REPORT_DATE") or ""),
        )[-5:]
        for m in annual_mis:
            rd = str(m.get("REPORT_DATE") or "")[:10]
            np_val = safe_float(m.get("HOLDER_PROFIT"))
            income_rows.append(compact_dict({
                "period": rd[:4],
                "rev": to_millions(safe_float(m.get("OPERATE_INCOME"))),
                "gp": to_millions(safe_float(m.get("GROSS_PROFIT"))),
                "op": None,
                "pbt": None,
                "np": to_millions(np_val),
                "eps": round_opt(safe_float(m.get("BASIC_EPS")), 3),
            }))
            if np_val is not None:
                raw_annual_np.append(np_val)

    stats = {
        "raw_annual_fcf": raw_annual_fcf,
        "raw_annual_np": raw_annual_np,
        "latest_annual_op": latest_annual_op,
        "latest_annual_fcf": latest_annual_fcf,
        "latest_bal_raw": latest_bal_raw,
        "fy_end": fy_end,
        "latest_period_date": latest_period_date,
    }
    return income_rows, balance_rows, cashflow_rows, stats


def compute_red_lines(is_financial: bool, stats: dict[str, Any]) -> list[str]:
    flags: list[str] = []
    bal = stats.get("latest_bal_raw") or {}
    cash = bal.get("cash")
    restricted = bal.get("restricted_cash")
    total_assets = bal.get("total_assets")
    st_debt = bal.get("st_debt") or 0.0
    lt_debt = bal.get("lt_debt") or 0.0
    equity = bal.get("equity")
    mi = bal.get("mi")
    total_equity = bal.get("total_equity")

    if restricted is not None and restricted > 0 and cash is not None and (cash + restricted) > 0:
        if restricted / (cash + restricted) > 0.30:
            flags.append("受限現金>30%")

    if (not is_financial) and cash is not None and total_assets and total_assets > 0 and equity and equity > 0:
        if (cash / total_assets > 0.20) and ((st_debt + lt_debt) / equity > 0.40):
            flags.append("存貸雙高")

    if mi is not None and total_equity and total_equity > 0:
        if mi / total_equity > 0.30:
            flags.append("少數股東>30%")

    latest_fcf = stats.get("latest_annual_fcf")
    if (not is_financial) and latest_fcf is not None and latest_fcf < 0:
        flags.append("負FCF回購")

    return flags


def compute_valuation(
    quote: dict[str, Any],
    latest_mi: dict[str, Any] | None,
    sec_type_zh: str,
    table_currency: str,
    fx_to_hkd: dict[str, float],
    is_financial: bool,
    stats: dict[str, Any],
    amount_ttm_hkd: float | None,
) -> dict[str, Any]:
    """Compute HKD valuation snapshot, tax-adjusted total yield & Bear/Base/Bull scenarios."""
    fx = fx_to_hkd.get(table_currency, 1.0)
    price = quote.get("price_hkd")
    change_pct = quote.get("change_pct")
    pe_ttm = quote.get("pe_ttm")
    pb = quote.get("pb")
    hk_mcap_hkd = quote.get("hk_mcap_hkd")
    ah_mcap_hkd = quote.get("ah_mcap_hkd") or hk_mcap_hkd
    issued_shares = quote.get("total_issued_shares")
    if not issued_shares and latest_mi:
        issued_shares = safe_float(latest_mi.get("ISSUED_COMMON_SHARES"))
    if not issued_shares and ah_mcap_hkd and price and price > 0:
        issued_shares = ah_mcap_hkd / price
    if not ah_mcap_hkd and issued_shares and price and price > 0:
        ah_mcap_hkd = issued_shares * price
    if not hk_mcap_hkd:
        hk_mcap_hkd = ah_mcap_hkd

    div_tax_rate = 0.10 if sec_type_zh in ("H股", "紅籌股") else 0.0
    div_yield_pretax = quote.get("div_yield_ttm_pct")
    div_yield_aftertax = (
        round(div_yield_pretax * (1.0 - div_tax_rate), 2)
        if div_yield_pretax is not None else None
    )
    buyback_yield_ttm = None
    if ah_mcap_hkd and ah_mcap_hkd > 0:
        amt_ttm_val = max(0.0, float(amount_ttm_hkd or 0.0))
        buyback_yield_ttm = round((amt_ttm_val / ah_mcap_hkd) * 100.0, 2)

    total_yield_aftertax = None
    if div_yield_aftertax is not None or buyback_yield_ttm is not None:
        total_yield_aftertax = round((div_yield_aftertax or 0.0) + (buyback_yield_ttm or 0.0), 2)

    bal = stats.get("latest_bal_raw") or {}
    strict_nc_raw = bal.get("strict_net_cash")
    mi_raw = bal.get("mi")
    strict_nc_hkd = (strict_nc_raw * fx) if (not is_financial and strict_nc_raw is not None) else None
    mi_hkd = (mi_raw * fx) if mi_raw is not None else 0.0

    latest_fcf_raw = stats.get("latest_annual_fcf")
    strict_fcf_hkd = (latest_fcf_raw * fx) if (not is_financial and latest_fcf_raw is not None) else None

    latest_op_raw = stats.get("latest_annual_op")
    ev_hkd = None
    if (not is_financial) and ah_mcap_hkd and ah_mcap_hkd > 0 and strict_nc_hkd is not None:
        ev_hkd = ah_mcap_hkd - strict_nc_hkd + mi_hkd

    ev_ebit = None
    if ev_hkd is not None and ev_hkd > 0 and latest_op_raw is not None and latest_op_raw > 0:
        val_ratio = ev_hkd / (latest_op_raw * fx)
        if 0 < val_ratio < 500:
            ev_ebit = round(val_ratio, 2)

    fcf_yield_pct = None
    if strict_fcf_hkd is not None and ah_mcap_hkd and ah_mcap_hkd > 0:
        fcf_yield_pct = round((strict_fcf_hkd / ah_mcap_hkd) * 100.0, 2)

    net_cash_mcap_pct = None
    if strict_nc_hkd is not None and ah_mcap_hkd and ah_mcap_hkd > 0:
        net_cash_mcap_pct = round((strict_nc_hkd / ah_mcap_hkd) * 100.0, 2)

    is_special_div_suspect = bool(div_yield_pretax is not None and div_yield_pretax >= 15.0)
    is_extreme_fcf_outlier = bool(fcf_yield_pct is not None and abs(fcf_yield_pct) > 100.0)

    # Bear / Base / Bull scenarios (HKD per share)
    annual_fcfs = stats.get("raw_annual_fcf") or []
    annual_nps = stats.get("raw_annual_np") or []
    anchor_metric: str | None = None
    anchor_val_hkd: float | None = None

    if not is_financial and annual_fcfs:
        avg_fcf = sum(annual_fcfs[-3:]) / len(annual_fcfs[-3:])
        if avg_fcf > 0:
            anchor_metric = "3Y平均嚴格FCF"
            anchor_val_hkd = avg_fcf * fx

    if anchor_val_hkd is None and annual_nps:
        avg_np = sum(annual_nps[-3:]) / len(annual_nps[-3:])
        if avg_np > 0:
            anchor_metric = "3Y平均歸母淨利"
            anchor_val_hkd = avg_np * fx

    bear_mult, base_mult, bull_mult = 10.0, 12.0, 15.0
    bear_target = base_target = bull_target = None
    if anchor_val_hkd and anchor_val_hkd > 0 and issued_shares and issued_shares > 0:
        nc_add = 0.0 if is_financial else (strict_nc_hkd or 0.0)
        bear_target = round(max(0.0, (anchor_val_hkd * 0.8 * bear_mult + nc_add) / issued_shares), 2)
        base_target = round(max(0.0, (anchor_val_hkd * 1.0 * base_mult + nc_add) / issued_shares), 2)
        bull_target = round(max(0.0, (anchor_val_hkd * 1.2 * bull_mult + nc_add) / issued_shares), 2)

    scenarios = compact_dict({
        "anchor_metric": anchor_metric,
        "anchor_val_hkd": round(anchor_val_hkd, 0) if anchor_val_hkd is not None else None,
        "issued_shares": round(issued_shares, 0) if issued_shares is not None else None,
        "net_cash_hkd": round(strict_nc_hkd, 0) if strict_nc_hkd is not None else None,
        "bear_mult": bear_mult,
        "base_mult": base_mult,
        "bull_mult": bull_mult,
        "bear": bear_target,
        "base": base_target,
        "bull": bull_target,
    })

    return compact_dict({
        "price_hkd": round_opt(price, 3),
        "change_pct": round_opt(change_pct, 2),
        "sec_type_zh": sec_type_zh,
        "div_tax_rate": div_tax_rate,
        "ah_mcap_hkd": round(ah_mcap_hkd, 0) if ah_mcap_hkd is not None else None,
        "hk_mcap_hkd": round(hk_mcap_hkd, 0) if hk_mcap_hkd is not None else None,
        "ev_hkd": round(ev_hkd, 0) if ev_hkd is not None else None,
        "pe_ttm": round_opt(pe_ttm, 2),
        "pb": round_opt(pb, 2),
        "ev_ebit": ev_ebit,
        "fcf_yield_pct": fcf_yield_pct,
        "net_cash_mcap_pct": net_cash_mcap_pct,
        "div_yield_pretax": round_opt(div_yield_pretax, 2),
        "div_yield_aftertax": div_yield_aftertax,
        "buyback_yield_ttm": buyback_yield_ttm,
        "total_yield_aftertax": total_yield_aftertax,
        "is_special_div_suspect": True if is_special_div_suspect else None,
        "is_extreme_fcf_outlier": True if is_extreme_fcf_outlier else None,
        "issued_shares": round(issued_shares, 0) if issued_shares is not None else None,
        "strict_net_cash_hkd": round(strict_nc_hkd, 0) if strict_nc_hkd is not None else None,
        "strict_fcf_hkd": round(strict_fcf_hkd, 0) if strict_fcf_hkd is not None else None,
        "scenarios": scenarios if scenarios else None,
    })


def _make_curr_label(table_currency: str, sec_type_zh: str) -> str:
    if table_currency == "RMB":
        return "人民幣折算口徑" if sec_type_zh == "非H股" else "人民幣 (RMB)"
    if table_currency == "HKD":
        return "港元 (HKD)"
    if table_currency == "USD":
        return "美元 (USD)"
    return table_currency or "港元 (HKD)"


def load_code_universe(codes_file: Path, anchor_test: bool) -> list[dict[str, Any]]:
    if anchor_test:
        return [
            {
                "code": c,
                "name_zh": ANCHOR_NAMES_ZH.get(c, c),
                "amount_ttm_hkd": None,
                "amount_all_hkd": None,
                "is_active_hkex": True,
            }
            for c in ANCHOR_CODES
        ]

    src = codes_file if codes_file.exists() else FALLBACK_SUMMARY_FILE
    if not src.exists():
        raise FileNotFoundError(f"Neither {codes_file} nor {FALLBACK_SUMMARY_FILE} exists.")
    data = json.loads(src.read_text(encoding="utf-8"))

    raw_items: list[dict[str, Any]] = []
    if isinstance(data, dict):
        if isinstance(data.get("codes"), list):
            raw_items = data["codes"]
        elif isinstance(data.get("companies"), list):
            raw_items = data["companies"]
        elif isinstance(data.get("companies"), dict):
            raw_items = list(data["companies"].values())
        else:
            raw_items = [v for v in data.values() if isinstance(v, dict) and v.get("code")]
    elif isinstance(data, list):
        raw_items = data

    dedup: dict[str, dict[str, Any]] = {}
    for item in raw_items:
        code = normalize_code(item.get("code"))
        if not code or not code.isdigit():
            continue
        dedup[code] = {
            "code": code,
            "name_zh": str(item.get("name_zh") or "").strip(),
            "company_en": str(item.get("company_en") or "").strip(),
            "amount_ttm_hkd": safe_float(item.get("amount_ttm_hkd")),
            "amount_all_hkd": safe_float(item.get("amount_all_hkd")),
            "is_active_hkex": bool(item.get("is_active_hkex", True)),
        }
    print(f"[input] Loaded {len(dedup)} unique stock codes from {src}", flush=True)
    return [dedup[k] for k in sorted(dedup.keys())]


def main() -> None:
    parser = argparse.ArgumentParser(description="Build 5-year 3-statement IFRS dataset for HKEX buyback stocks.")
    parser.add_argument("--codes-file", type=Path, default=DEFAULT_CODES_FILE)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT_FILE)
    parser.add_argument("--anchor-test", action="store_true", help="Run only on the 11 core anchor tickers.")
    parser.add_argument("--incremental", action="store_true", help="Keep existing 5Y statements; only fetch missing codes & refresh live quotes/valuations.")
    parser.add_argument("--workers", type=int, default=6)
    args = parser.parse_args()

    sys.path.insert(0, str(ROOT / "pwa" / "backend"))
    import history_engine as hist_mod

    t_start = time.time()
    universe = load_code_universe(args.codes_file, args.anchor_test)
    all_codes = [u["code"] for u in universe]
    meta_by_code = {u["code"]: u for u in universe}

    # Load existing dataset if incremental
    existing_companies: dict[str, dict[str, Any]] = {}
    if args.incremental and args.out.exists():
        try:
            old = json.loads(args.out.read_text(encoding="utf-8"))
            existing_companies = old.get("companies") or {}
            print(f"[incremental] Loaded {len(existing_companies)} existing companies from {args.out}", flush=True)
        except Exception as exc:
            print(f"[incremental] Could not load existing file ({exc}); running full fetch.", file=sys.stderr)

    # Determine which codes need EastMoney statement fetches
    codes_to_fetch: list[str] = []
    for c in all_codes:
        prev = existing_companies.get(c)
        if not args.incremental or not prev or (not prev.get("i") and not prev.get("b") and not prev.get("c")):
            codes_to_fetch.append(c)

    fx_to_hkd, fx_source = fetch_fx_to_hkd()
    print(f"[fx] Source: {fx_source} | rates->HKD: {fx_to_hkd}", flush=True)

    print(f"[quote] Fetching live Tencent quotes for {len(all_codes)} codes ...", flush=True)
    quotes = fetch_tencent_quotes(all_codes, batch_size=50, workers=args.workers)
    print(f"[quote] Received {len(quotes)}/{len(all_codes)} live quotes", flush=True)

    em_bundle = fetch_eastmoney_bundle(codes_to_fetch, workers=args.workers)

    companies_out: dict[str, dict[str, Any]] = {}
    curr_counts: dict[str, int] = {}
    org_counts: dict[str, int] = {}
    with_3stmt = 0
    with_quote = 0
    with_val = 0
    anchor_diags: list[str] = []

    for code in all_codes:
        umeta = meta_by_code[code]
        quote = quotes.get(code) or {}
        if quote.get("price_hkd"):
            with_quote += 1
        is_delisted = bool(not quote.get("price_hkd") and not umeta.get("is_active_hkex", True))

        if code not in codes_to_fetch and code in existing_companies:
            # Incremental reuse of statements + metadata, refresh valuation with live quote/FX/TTM buyback
            prev = dict(existing_companies[code])
            raw_name = umeta.get("name_zh") or prev.get("name_zh") or code
            name_zh = hist_mod.DELISTED_NAME_OVERRIDES_ZH.get(code, hist_mod.to_hk_traditional(raw_name))
            org_type = prev.get("org_type") or "一般企業"
            is_financial = bool(prev.get("is_financial", org_type in FINANCIAL_ORGS))
            table_currency = prev.get("curr") or prev.get("table_currency") or "HKD"
            sec_type_zh = prev.get("sec_type_zh") or "非H股"
            i_rows = prev.get("i") or []
            b_rows = prev.get("b") or []
            c_rows = prev.get("c") or []
            has_statements = bool(i_rows or b_rows or c_rows)
            red_lines = (prev.get("red_lines") or []) if has_statements else []

            prev_val = prev.get("val") or {}

            # Reconstruct stats from stored millions arrays for valuation refresh
            annual_fcfs = [r["strict_fcf"] * 1e6 for r in c_rows if len(str(r.get("period", ""))) == 4 and r.get("strict_fcf") is not None]
            annual_nps = [r["np"] * 1e6 for r in i_rows if len(str(r.get("period", ""))) == 4 and r.get("np") is not None]
            annual_ops = [r["op"] * 1e6 for r in i_rows if len(str(r.get("period", ""))) == 4 and r.get("op") is not None]
            last_bal = b_rows[-1] if b_rows else {}
            stats = {
                "raw_annual_fcf": annual_fcfs,
                "raw_annual_np": annual_nps,
                "latest_annual_op": annual_ops[-1] if annual_ops else None,
                "latest_annual_fcf": annual_fcfs[-1] if annual_fcfs else None,
                "latest_bal_raw": {
                    "strict_net_cash": (last_bal["strict_net_cash"] * 1e6) if last_bal.get("strict_net_cash") is not None else None,
                    "mi": (last_bal["mi"] * 1e6) if last_bal.get("mi") is not None else None,
                },
            }
            fake_mi = {"ISSUED_COMMON_SHARES": prev_val.get("issued_shares")}
            val = compute_valuation(
                quote=quote,
                latest_mi=fake_mi,
                sec_type_zh=sec_type_zh,
                table_currency=table_currency,
                fx_to_hkd=fx_to_hkd,
                is_financial=is_financial,
                stats=stats,
                amount_ttm_hkd=umeta.get("amount_ttm_hkd"),
            )
            is_reit = bool(not has_statements and ("房" in name_zh or "信託" in name_zh or "REIT" in (umeta.get("company_en") or "").upper()))
            entry = {
                "code": code,
                "name_zh": name_zh,
                "org_type": org_type,
                "is_financial": is_financial,
                "is_reit": is_reit,
                "has_statements": has_statements,
                "is_delisted": is_delisted,
                "curr": table_currency,
                "curr_label": _make_curr_label(table_currency, sec_type_zh),
                "sec_type_zh": sec_type_zh,
                "div_tax_rate": val.get("div_tax_rate", 0.0),
                "red_lines": red_lines,
                "i": i_rows,
                "b": b_rows,
                "c": c_rows,
                "val": val,
            }
            if prev.get("fy_end") and prev.get("fy_end") != "12-31":
                entry["fy_end"] = prev["fy_end"]
        else:
            sec_info = em_bundle["sec_info"].get(code) or {}
            mi_map = em_bundle["main_ind"].get(code) or {}
            inc_map = em_bundle["income"].get(code) or {}
            bal_map = em_bundle["balance"].get(code) or {}
            cf_map = em_bundle["cashflow"].get(code) or {}

            latest_mi = max(mi_map.values(), key=lambda x: str(x.get("REPORT_DATE") or "")) if mi_map else None
            raw_org = str((latest_mi or {}).get("ORG_TYPE") or "").strip()
            org_type = ORG_TYPE_MAP.get(raw_org, "一般企業")
            is_financial = org_type in FINANCIAL_ORGS

            raw_sec = str(sec_info.get("SECURITY_TYPE") or "").strip()
            sec_type_zh = SEC_TYPE_MAP.get(raw_sec, "非H股")

            table_currency, fx_diag = detect_table_currency(
                code=code,
                quote=quote,
                latest_mi=latest_mi,
                sec_info=sec_info,
                is_financial=is_financial,
                fx_to_hkd=fx_to_hkd,
            )

            i_rows, b_rows, c_rows, stats = build_company_statements(
                code=code,
                mi_map=mi_map,
                inc_map=inc_map,
                bal_map=bal_map,
                cf_map=cf_map,
                is_financial=is_financial,
            )
            has_statements = bool(i_rows or b_rows or c_rows)
            red_lines = compute_red_lines(is_financial, stats) if has_statements else []
            val = compute_valuation(
                quote=quote,
                latest_mi=latest_mi,
                sec_type_zh=sec_type_zh,
                table_currency=table_currency,
                fx_to_hkd=fx_to_hkd,
                is_financial=is_financial,
                stats=stats,
                amount_ttm_hkd=umeta.get("amount_ttm_hkd"),
            )

            # Prefer official HKEX Traditional Chinese name, then EastMoney (S2T), then Tencent (S2T)
            raw_name = (
                umeta.get("name_zh")
                or str((latest_mi or {}).get("SECURITY_NAME_ABBR") or "").strip()
                or str(sec_info.get("SECURITY_NAME_ABBR") or "").strip()
                or quote.get("name_qt")
                or code
            )
            name_zh = hist_mod.DELISTED_NAME_OVERRIDES_ZH.get(code, hist_mod.to_hk_traditional(raw_name))
            is_reit = bool(not has_statements and ("房" in name_zh or "信託" in name_zh or "REIT" in (umeta.get("company_en") or "").upper()))

            entry = {
                "code": code,
                "name_zh": name_zh,
                "org_type": org_type,
                "is_financial": is_financial,
                "is_reit": is_reit,
                "has_statements": has_statements,
                "is_delisted": is_delisted,
                "curr": table_currency,
                "curr_label": _make_curr_label(table_currency, sec_type_zh),
                "sec_type_zh": sec_type_zh,
                "div_tax_rate": val.get("div_tax_rate", 0.0),
                "red_lines": red_lines,
                "i": i_rows,
                "b": b_rows,
                "c": c_rows,
                "val": val,
            }
            if stats["fy_end"] and stats["fy_end"] != "12-31":
                entry["fy_end"] = stats["fy_end"]

            if code in ANCHOR_CODES:
                latest_i = i_rows[-1] if i_rows else {}
                latest_b = b_rows[-1] if b_rows else {}
                latest_c = c_rows[-1] if c_rows else {}
                fy_i = next((r for r in reversed(i_rows) if len(r["period"]) == 4), {})
                fy_c = next((r for r in reversed(c_rows) if len(r["period"]) == 4), {})
                anchor_diags.append(
                    f"{code} {name_zh:<8} | org={org_type} fin={is_financial} sec={sec_type_zh} | "
                    f"curr={table_currency} diag={fx_diag} | "
                    f"FY({fy_i.get('period','-')}) rev={fy_i.get('rev')} np={fy_i.get('np')} fcf={fy_c.get('strict_fcf')} | "
                    f"latest({latest_b.get('period','-')}) nc={latest_b.get('strict_net_cash')} | "
                    f"p={val.get('price_hkd')} pe={val.get('pe_ttm')} pb={val.get('pb')} "
                    f"div_at={val.get('div_yield_aftertax')}% fcf_y={val.get('fcf_yield_pct')}% "
                    f"nc/mc={val.get('net_cash_mcap_pct')}% flags={red_lines} | "
                    f"sc={val.get('scenarios', {}).get('anchor_metric')} "
                    f"B/Base/Bull={val.get('scenarios', {}).get('bear')}/{val.get('scenarios', {}).get('base')}/{val.get('scenarios', {}).get('bull')}"
                )

        if entry["i"] or entry["b"] or entry["c"]:
            with_3stmt += 1
        if entry["val"].get("price_hkd"):
            with_val += 1
        curr_counts[entry["curr"]] = curr_counts.get(entry["curr"], 0) + 1
        org_counts[entry["org_type"]] = org_counts.get(entry["org_type"], 0) + 1
        companies_out[code] = entry

    hkt = timezone(timedelta(hours=8))
    total = len(all_codes)
    cov_stmt_pct = round((with_3stmt / total * 100.0), 1) if total else 0.0
    cov_quote_pct = round((with_quote / total * 100.0), 1) if total else 0.0

    payload = {
        "updated_at_hkt": datetime.now(hkt).strftime("%Y-%m-%d %H:%M:%S HKT"),
        "unit": UNIT_LABEL,
        "fx_to_hkd": fx_to_hkd,
        "fx_source": fx_source,
        "provenance": PROVENANCE_LABEL,
        "coverage": {
            "total_codes": total,
            "with_statements": with_3stmt,
            "with_quotes": with_quote,
            "stmt_pct": cov_stmt_pct,
            "quote_pct": cov_quote_pct,
            "currencies": curr_counts,
            "org_types": org_counts,
        },
        "schema": {
            "i": "損益表陣列（單位：百萬元，eps除外，幣種見 curr）：period, rev, gp, op, fin_cost, pbt, tax, mi_pnl, np, eps",
            "b": "資產負債表陣列（單位：百萬元，幣種見 curr）：period, cash(不含受限現金), restricted_cash, liquid_inv, st_debt, lt_debt, notes_debt(獨立列示), lease_debt, total_assets, total_liab, mi, equity, total_equity, strict_net_cash(非金融：cash - st_debt - lt_debt - lease_debt)",
            "c": "現金流量表陣列（單位：百萬元，幣種見 curr）：period, cfo, capex(正值；優先购建固定资产，缺省回退购建无形资产及其他资产), cfi, cff, div_paid(正值), strict_fcf(非金融：cfo - capex)",
            "val": "港元估值快照（市值/EV/情境基數均為完整港元，非百萬元）：ah_mcap_hkd(A+H總市值分母), hk_mcap_hkd, ev_hkd(ah_mcap - strict_net_cash + mi), pe_ttm, pb, ev_ebit, fcf_yield_pct, net_cash_mcap_pct, div_yield_pretax, div_yield_aftertax(H股/紅籌10%，非H股0%，絕不扣20%港股通稅), buyback_yield_ttm, total_yield_aftertax, scenarios(3Y平均正FCF或歸母淨利，熊10x*0.8/基12x*1.0/牛15x*1.2)",
            "currency_note": "EastMoney F10 CURRENCY 欄位固定標註 HKD，實測會將多數港股報表折算為 RMB（CNY）；本腳本以即時騰訊 price/pb 及 price/pe_ttm 反推隱含匯率，精準偵測 curr 並換算至港元估值。",
        },
        "companies": companies_out,
    }

    args.out.parent.mkdir(parents=True, exist_ok=True)
    raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    # Sanity guard: ensure zero literal dollar sign characters in generated JSON
    if b"$" in raw_bytes:
        raw_bytes = raw_bytes.replace(b"$", b"")
    args.out.write_bytes(raw_bytes)
    gz_len = len(gzip.compress(raw_bytes, compresslevel=6))

    elapsed = time.time() - t_start
    print(f"\n[done] Wrote {args.out} in {elapsed:.1f}s", flush=True)
    print(f"[size] raw={len(raw_bytes)/1024/1024:.2f} MB | gzip={gz_len/1024/1024:.2f} MB", flush=True)
    print(
        f"[coverage] codes={total} | statements={with_3stmt} ({cov_stmt_pct}%) | "
        f"quotes={with_quote} ({cov_quote_pct}%) | currencies={curr_counts} | orgs={org_counts}",
        flush=True,
    )
    if anchor_diags:
        print("\n=== ANCHOR VERIFICATION ===")
        for line in anchor_diags:
            print("  " + line)


if __name__ == "__main__":
    main()
