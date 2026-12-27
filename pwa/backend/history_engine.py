"""
Historical HKEX Buyback Database, Analytics, Signal Comparison & SQLite Engine.

Uses ONLY Python 3.12 standard library so GitHub Actions and lightweight serverless
environments can run incremental syncs with zero extra packages.
"""

from __future__ import annotations

import json
import re
import sqlite3
from bisect import bisect_right
from collections import defaultdict
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple
from urllib.request import Request, urlopen

HKT = timezone(timedelta(hours=8))

DEFAULT_FX_TO_HKD: Dict[str, float] = {
    "HKD": 1.0,
    "RMB": 1.085,
    "CNY": 1.085,
    "USD": 7.78,
    "GBP": 9.85,
    "EUR": 8.35,
    "MYR": 1.75,
    "SGD": 5.85,
    "JPY": 0.052,
    "AUD": 5.10,
    "CAD": 5.60,
}

FX_API_URL = "https://open.er-api.com/v6/latest/HKD"

SHARD_COLUMNS: List[str] = [
    "trading_date",
    "publish_date",
    "code",
    "shares",
    "high",
    "low",
    "amount",
    "curr_idx",
    "method_idx",
    "cancel",
    "treasury",
    "cum_shares",
    "cum_pct",
    "sec_idx",
]

MIN_TRADING_DATE = "2024-01-01"
PRE_TREASURY_REGIME_CUTOFF = "2024-06-11"


def now_hkt_str() -> str:
    return datetime.now(HKT).strftime("%Y-%m-%d %H:%M:%S HKT")


def fetch_fx_to_hkd(timeout: int = 10) -> Tuple[Dict[str, float], str]:
    """Fetch live FX conversion rates to HKD from open.er-api.com with graceful fallback."""
    rates = dict(DEFAULT_FX_TO_HKD)
    updated_at = "fallback-default"
    try:
        req = Request(FX_API_URL, headers={"User-Agent": "Mozilla/5.0"})
        with urlopen(req, timeout=timeout) as resp:
            payload = json.loads(resp.read().decode("utf-8"))
        api_rates = payload.get("rates") or {}
        if payload.get("result") == "success" and api_rates:
            for code in ("CNY", "USD", "GBP", "EUR", "MYR", "SGD", "JPY", "AUD", "CAD"):
                per_hkd = api_rates.get(code)
                if per_hkd and float(per_hkd) > 0:
                    rates[code] = round(1.0 / float(per_hkd), 6)
            rates["RMB"] = rates["CNY"]
            rates["HKD"] = 1.0
            updated_at = str(payload.get("time_last_update_utc") or now_hkt_str())
    except Exception:
        pass
    return rates, updated_at


def fx_rate(curr: str, fx_to_hkd: Dict[str, float]) -> float:
    c = (curr or "HKD").upper().strip()
    if c == "RMB":
        return float(fx_to_hkd.get("RMB", fx_to_hkd.get("CNY", DEFAULT_FX_TO_HKD["RMB"])))
    if c == "CNY":
        return float(fx_to_hkd.get("CNY", fx_to_hkd.get("RMB", DEFAULT_FX_TO_HKD["CNY"])))
    return float(fx_to_hkd.get(c, DEFAULT_FX_TO_HKD.get(c, 1.0)))


def normalize_currency(curr: str) -> str:
    c = (curr or "HKD").upper().strip()
    if c == "CNY":
        return "RMB"
    return c or "HKD"


def record_dedup_key(rec: Dict[str, Any]) -> Tuple[str, str, str, str, int, float]:
    code = str(rec.get("code") or "").strip().zfill(5)
    tdate = str(rec.get("trading_date") or "").replace("/", "-").strip()
    sec_type = str(rec.get("sec_type") or "").strip()
    method = str(rec.get("method") or "").strip()
    shares = int(rec.get("shares") or 0)
    agg = round(float(rec.get("aggregate_price") or 0.0), 2)
    return (code, tdate, sec_type, method, shares, agg)


def _round_price(val: Any) -> Optional[float]:
    if val is None:
        return None
    f = float(val)
    r = round(f, 4)
    return int(r) if r.is_integer() else r


def _round_amount(val: Any) -> Optional[float | int]:
    if val is None:
        return None
    r = round(float(val), 2)
    return int(r) if r.is_integer() else r


def _round_pct(val: Any) -> Optional[float]:
    if val is None:
        return None
    return round(float(val), 8)


def _is_a_share_sec(sec_type: str) -> bool:
    s = (sec_type or "").upper()
    return "A SHARE" in s or s == "A SHARES"


def _is_valid_zh_name(name_zh: str, company_en: str) -> bool:
    if not name_zh:
        return False
    nz = name_zh.strip()
    ce = (company_en or "").strip()
    if not nz or nz == ce:
        return False
    return any("\u4e00" <= ch <= "\u9fff" for ch in nz)


_NOTE_PAREN_RE = re.compile(r"\(\s*notes?\s*[^)]*\)", flags=re.IGNORECASE)
_NOTE_WORD_RE = re.compile(r"\bnotes?\s*\d+", flags=re.IGNORECASE)


def _norm_method(method: str) -> str:
    m = _NOTE_PAREN_RE.sub("", method or "")
    m = re.sub(r"\s+", " ", m).strip().lower()
    return m


def _has_note_marker(method: str) -> bool:
    return bool(_NOTE_WORD_RE.search(method or ""))


def _valid_cum_pct(val: Any) -> Optional[float]:
    """Return cumulative_pct only when mathematically plausible in [0.0, 1.0]."""
    if val is None:
        return None
    f = float(val)
    if 0.0 <= f <= 1.0:
        return f
    return None


def _compute_hk_trading_dates(records: Sequence[Dict[str, Any]]) -> List[str]:
    """Return sorted HKEX Main Board trading dates (dates with at least one HKD Exchange row)."""
    hkd_dates = sorted(
        {
            r["trading_date"]
            for r in records
            if normalize_currency(r.get("currency") or "") == "HKD"
            and date.fromisoformat(r["trading_date"]).weekday() < 5
        }
    )
    if hkd_dates:
        return hkd_dates
    return sorted({r["trading_date"] for r in records})


def merge_and_dedup_records(
    raw_records: Iterable[Dict[str, Any]],
    min_trading_date: str = MIN_TRADING_DATE,
) -> List[Dict[str, Any]]:
    """
    Filter to trading_date >= min_trading_date, deduplicate exact duplicates by
    (code, trading_date, sec_type, method, shares, round(aggregate_price or 0, 2)),
    and collapse HKEX amendment re-filings where (code, trading_date, sec_type,
    shares, currency, high_price, low_price, normalized_method) match across
    publish_dates or (Note N) corrections (keeping latest publish_date).
    """
    sorted_input = sorted(
        raw_records,
        key=lambda r: (
            str(r.get("publish_date") or ""),
            str(r.get("trading_date") or "").replace("/", "-"),
            str(r.get("code") or ""),
        ),
    )
    by_key: Dict[Tuple[str, str, str, str, int, float], Dict[str, Any]] = {}
    for raw in sorted_input:
        tdate = str(raw.get("trading_date") or "").replace("/", "-").strip()
        if not tdate or tdate < min_trading_date:
            continue
        code = str(raw.get("code") or "").strip().zfill(5)
        if not code.isdigit():
            continue
        pdate = str(raw.get("publish_date") or "").replace("/", "-").strip()
        sec_type = str(raw.get("sec_type") or "").strip()
        method = str(raw.get("method") or "").strip()
        company_en = str(raw.get("company_en") or "").strip()
        name_zh = str(raw.get("name_zh") or company_en).strip()
        curr = normalize_currency(str(raw.get("currency") or "HKD"))

        norm: Dict[str, Any] = {
            "trading_date": tdate,
            "publish_date": pdate,
            "code": code,
            "company_en": company_en,
            "name_zh": name_zh,
            "name_matched": bool(raw.get("name_matched", _is_valid_zh_name(name_zh, company_en))),
            "sec_type": sec_type,
            "shares": int(raw["shares"]) if raw.get("shares") is not None else None,
            "high_price": float(raw["high_price"]) if raw.get("high_price") is not None else None,
            "low_price": float(raw["low_price"]) if raw.get("low_price") is not None else None,
            "aggregate_price": float(raw["aggregate_price"]) if raw.get("aggregate_price") is not None else None,
            "currency": curr,
            "method": method,
            "total_repurchased": int(raw["total_repurchased"]) if raw.get("total_repurchased") is not None else None,
            "for_cancellation": int(raw["for_cancellation"]) if raw.get("for_cancellation") is not None else None,
            "for_treasury": int(raw["for_treasury"]) if raw.get("for_treasury") is not None else None,
            "cumulative_shares": raw.get("cumulative_shares"),
            "cumulative_pct": float(raw["cumulative_pct"]) if raw.get("cumulative_pct") is not None else None,
        }

        key = record_dedup_key(norm)
        prev = by_key.get(key)
        if prev is not None:
            if not norm["name_matched"] and prev["name_matched"]:
                norm["name_zh"] = prev["name_zh"]
                norm["name_matched"] = True
            if norm["cumulative_pct"] is None and prev["cumulative_pct"] is not None:
                norm["cumulative_pct"] = prev["cumulative_pct"]
            if norm["cumulative_shares"] is None and prev["cumulative_shares"] is not None:
                norm["cumulative_shares"] = prev["cumulative_shares"]
        by_key[key] = norm

    # Pass 2: Collapse amendment re-filings across publish_date or Note markers
    amend_groups: Dict[Tuple[Any, ...], List[Dict[str, Any]]] = defaultdict(list)
    for rec in by_key.values():
        gkey = (
            rec["code"],
            rec["trading_date"],
            rec["sec_type"],
            rec["shares"],
            rec["currency"],
            round(rec["high_price"], 4) if rec["high_price"] is not None else None,
            round(rec["low_price"], 4) if rec["low_price"] is not None else None,
            _norm_method(rec["method"]),
        )
        amend_groups[gkey].append(rec)

    merged: List[Dict[str, Any]] = []
    for grp in amend_groups.values():
        if len(grp) == 1:
            merged.append(grp[0])
            continue
        pub_dates = {r["publish_date"] for r in grp}
        has_note = any(_has_note_marker(r["method"]) for r in grp)
        if len(pub_dates) > 1 or has_note:
            grp_sorted = sorted(
                grp,
                key=lambda r: (
                    r["publish_date"],
                    1 if _has_note_marker(r["method"]) else 0,
                ),
            )
            winner = dict(grp_sorted[-1])
            for older in reversed(grp_sorted[:-1]):
                if not winner["name_matched"] and older["name_matched"]:
                    winner["name_zh"] = older["name_zh"]
                    winner["name_matched"] = True
                if winner["cumulative_pct"] is None and older["cumulative_pct"] is not None:
                    winner["cumulative_pct"] = older["cumulative_pct"]
                if winner["cumulative_shares"] is None and older["cumulative_shares"] is not None:
                    winner["cumulative_shares"] = older["cumulative_shares"]
            merged.append(winner)
        else:
            # Distinct same-day tranches on identical publish_date with no Note marker: keep all
            merged.extend(grp)

    merged.sort(
        key=lambda r: (
            r["trading_date"],
            r["code"],
            r["sec_type"],
            r["method"],
            -(r["aggregate_price"] or 0.0),
            r["publish_date"],
        )
    )
    return merged


def apply_stock_names(
    records: List[Dict[str, Any]],
    stock_names_zh: Dict[str, str],
) -> None:
    """In-place upgrade of Traditional Chinese names using authoritative mapping."""
    for r in records:
        code = r["code"]
        zh = stock_names_zh.get(code)
        if zh and zh.strip():
            r["name_zh"] = zh.strip()
            r["name_matched"] = True
        elif not r.get("name_matched"):
            if _is_valid_zh_name(r.get("name_zh", ""), r.get("company_en", "")):
                r["name_matched"] = True
            else:
                r["name_zh"] = r.get("company_en") or code
                r["name_matched"] = False


def build_year_shard(year: int, records: Sequence[Dict[str, Any]]) -> Dict[str, Any]:
    """Build a compact columnar JSON shard for one calendar year of trading_date."""
    currencies: List[str] = []
    curr_map: Dict[str, int] = {}
    methods: List[str] = []
    method_map: Dict[str, int] = {}
    sec_types: List[str] = []
    sec_map: Dict[str, int] = {}
    companies: Dict[str, List[str]] = {}

    def _intern(val: str, pool: List[str], mapping: Dict[str, int]) -> int:
        idx = mapping.get(val)
        if idx is None:
            idx = len(pool)
            pool.append(val)
            mapping[val] = idx
        return idx

    rows: List[List[Any]] = []
    year_prefix = f"{year}-"
    filtered = [r for r in records if str(r["trading_date"]).startswith(year_prefix)]
    filtered.sort(
        key=lambda r: (
            r["trading_date"],
            r["code"],
            r["sec_type"],
            r["method"],
            -(r["aggregate_price"] or 0.0),
        )
    )

    for r in filtered:
        code = r["code"]
        curr = r["currency"] or "HKD"
        method = r["method"] or ""
        sec = r["sec_type"] or ""

        ci = _intern(curr, currencies, curr_map)
        mi = _intern(method, methods, method_map)
        si = _intern(sec, sec_types, sec_map)

        # Keep most recent non-empty Chinese/English pair per code
        prev_c = companies.get(code)
        en = r.get("company_en") or (prev_c[1] if prev_c else "")
        zh = r.get("name_zh") or en
        if prev_c is None or (_is_valid_zh_name(zh, en) or not _is_valid_zh_name(prev_c[0], prev_c[1])):
            companies[code] = [zh, en]

        cum_sh = r.get("cumulative_shares")
        if isinstance(cum_sh, float) and cum_sh.is_integer():
            cum_sh = int(cum_sh)

        rows.append(
            [
                r["trading_date"],
                r["publish_date"],
                code,
                r["shares"],
                _round_price(r["high_price"]),
                _round_price(r["low_price"]),
                _round_amount(r["aggregate_price"]),
                ci,
                mi,
                r["for_cancellation"],
                r["for_treasury"],
                cum_sh,
                _round_pct(r["cumulative_pct"]),
                si,
            ]
        )

    return {
        "year": year,
        "currencies": currencies,
        "methods": methods,
        "sec_types": sec_types,
        "companies": dict(sorted(companies.items())),
        "columns": list(SHARD_COLUMNS),
        "rows": rows,
    }


def load_year_shard(shard: Dict[str, Any]) -> List[Dict[str, Any]]:
    """Decode a compact columnar shard dict back into flat normalized record dicts."""
    currencies = shard.get("currencies") or ["HKD"]
    methods = shard.get("methods") or [""]
    sec_types = shard.get("sec_types") or [""]
    companies = shard.get("companies") or {}
    cols = shard.get("columns") or SHARD_COLUMNS
    col_pos = {name: idx for idx, name in enumerate(cols)}

    out: List[Dict[str, Any]] = []
    for row in shard.get("rows") or []:
        tdate = row[col_pos["trading_date"]]
        pdate = row[col_pos["publish_date"]]
        code = str(row[col_pos["code"]]).zfill(5)
        comp = companies.get(code) or [code, ""]
        zh = str(comp[0]) if len(comp) > 0 else code
        en = str(comp[1]) if len(comp) > 1 else ""
        ci = row[col_pos["curr_idx"]]
        mi = row[col_pos["method_idx"]]
        si = row[col_pos["sec_idx"]]
        curr = currencies[ci] if ci is not None and 0 <= ci < len(currencies) else "HKD"
        method = methods[mi] if mi is not None and 0 <= mi < len(methods) else ""
        sec_type = sec_types[si] if si is not None and 0 <= si < len(sec_types) else ""
        shares = row[col_pos["shares"]]
        high_p = row[col_pos["high"]]
        low_p = row[col_pos["low"]]
        agg = row[col_pos["amount"]]
        cancel = row[col_pos["cancel"]]
        treasury = row[col_pos["treasury"]]
        cum_sh = row[col_pos["cum_shares"]]
        cum_pct = row[col_pos["cum_pct"]]

        out.append(
            {
                "trading_date": str(tdate),
                "publish_date": str(pdate),
                "code": code,
                "name_zh": zh,
                "company_en": en,
                "name_matched": _is_valid_zh_name(zh, en),
                "sec_type": sec_type,
                "shares": int(shares) if shares is not None else None,
                "high_price": float(high_p) if high_p is not None else None,
                "low_price": float(low_p) if low_p is not None else None,
                "aggregate_price": float(agg) if agg is not None else None,
                "currency": curr,
                "method": method,
                "total_repurchased": None,
                "for_cancellation": int(cancel) if cancel is not None else None,
                "for_treasury": int(treasury) if treasury is not None else None,
                "cumulative_shares": cum_sh,
                "cumulative_pct": float(cum_pct) if cum_pct is not None else None,
            }
        )
    return out


def _effective_cancel_treasury(r: Dict[str, Any]) -> Tuple[int, int]:
    """
    Safely derive per-row cancellation vs treasury share counts without double counting
    multi-day cumulative NDR totals (e.g. Andre Juice 2218).
    """
    shares = int(r.get("shares") or 0)
    if shares <= 0:
        return (0, 0)
    cancel = r.get("for_cancellation")
    treasury = r.get("for_treasury")
    tdate = str(r.get("trading_date") or "")

    c_val = int(cancel) if cancel is not None and int(cancel) >= 0 else None
    t_val = int(treasury) if treasury is not None and int(treasury) >= 0 else None

    if c_val is not None and t_val is not None:
        total = c_val + t_val
        if total == shares:
            return (c_val, t_val)
        if total > 0:
            # Multi-day aggregate row: allocate proportionally to today's shares
            alloc_c = int(round(shares * (c_val / total)))
            return (alloc_c, shares - alloc_c)
        return (0, 0)

    if c_val is not None and t_val is None:
        if c_val == shares:
            return (shares, 0)
        if c_val == 0:
            return (0, shares) if tdate >= PRE_TREASURY_REGIME_CUTOFF else (0, 0)
        return (min(c_val, shares), 0)

    if t_val is not None and c_val is None:
        if t_val == shares:
            return (0, shares)
        if t_val == 0:
            return (shares, 0)
        return (0, min(t_val, shares))

    # Both blank: prior to HKEX treasury shares regime (2024-06-11), all repurchases were cancelled
    if tdate and tdate < PRE_TREASURY_REGIME_CUTOFF:
        return (shares, 0)
    return (0, 0)


def _compute_streak(active_idx_set: set[int], end_idx: int) -> int:
    streak = 0
    cursor = end_idx
    while cursor >= 0 and cursor in active_idx_set:
        streak += 1
        cursor -= 1
    return streak


def _weighted_vwap(rows: Sequence[Tuple[float, int]]) -> Optional[float]:
    tot_amt = 0.0
    tot_sh = 0
    for amt_hkd, sh in rows:
        if amt_hkd > 0 and sh > 0:
            tot_amt += amt_hkd
            tot_sh += sh
    if tot_sh <= 0:
        return None
    return round(tot_amt / tot_sh, 4)


def _detect_qa_outlier(r: Dict[str, Any]) -> Optional[Dict[str, Any]]:
    """
    Detect extreme official HKEX XLS input typos without altering raw records.
    Preserves USD ADR ratios (e.g. 02525 1:8 ADR where ratio ~ 0.125).
    """
    sh = int(r.get("shares") or 0)
    agg = r.get("aggregate_price")
    hp = r.get("high_price")
    lp = r.get("low_price")
    if sh <= 0 or agg is None or float(agg) <= 0:
        return None
    if (hp is None or float(hp) <= 0) and (lp is None or float(lp) <= 0):
        return None
    hp_f = float(hp) if hp is not None and float(hp) > 0 else None
    lp_f = float(lp) if lp is not None and float(lp) > 0 else None
    mid = ((hp_f or lp_f) + (lp_f or hp_f)) / 2.0  # type: ignore[operator]
    if mid <= 0:
        return None
    agg_f = float(agg)
    vwap = agg_f / sh
    ratio = vwap / mid
    curr = normalize_currency(r.get("currency") or "HKD")

    if not (ratio > 2.5 or ratio < 0.05 or (curr == "HKD" and ratio < 0.25)):
        return None

    # Distinguish single-price typo (e.g. 00213 high=370.0, low=None, agg/shares=0.37)
    # from aggregate-price typo (e.g. 09999 agg=21.64, vwap=0.00047).
    if lp_f is None and ratio < 0.01 and vwap >= 0.01:
        outlier_type = "price_typo"
        eff_amount = agg_f
        note = f"官方最高價疑誤填（{hp_f}，推算均價 {vwap:.4f}），保留原金額並剔除異常高低價統計"
    else:
        outlier_type = "amount_typo"
        eff_amount = round(sh * mid, 2)
        note = f"官方總代價疑誤填（{agg_f:,.2f}，均價/中價比 {ratio:.4f}），彙總改按股數×中價（{eff_amount:,.2f} {curr}）並剔除異常 VWAP"

    return {
        "trading_date": r["trading_date"],
        "publish_date": r["publish_date"],
        "code": r["code"],
        "name_zh": r.get("name_zh") or r.get("company_en") or r["code"],
        "curr": curr,
        "raw_amount": round(agg_f, 2),
        "raw_high": hp_f,
        "raw_low": lp_f,
        "shares": sh,
        "eff_amount": eff_amount,
        "ratio": round(ratio, 4),
        "outlier_type": outlier_type,
        "eff_amount_note": note,
    }


def build_companies_summary(
    records: Sequence[Dict[str, Any]],
    all_trading_dates: Sequence[str],
    fx_to_hkd: Dict[str, float],
    latest_publish_date: str = "",
    hk_trading_dates: Optional[Sequence[str]] = None,
) -> Dict[str, Any]:
    """Build per-company rolling metrics across 2024-present using HK trading-date calendars for streaks/windows."""
    cal_dates = list(hk_trading_dates) if hk_trading_dates else list(all_trading_dates)
    if not cal_dates:
        return {
            "as_of_trading_date": "",
            "as_of_publish_date": latest_publish_date,
            "total_companies": 0,
            "total_trading_dates": 0,
            "fx_to_hkd": fx_to_hkd,
            "updated_at_hkt": now_hkt_str(),
            "companies": [],
        }

    as_of = cal_dates[-1]
    as_of_d = date.fromisoformat(as_of)
    ttm_cutoff = (as_of_d - timedelta(days=365)).isoformat()
    date_to_idx = {d: i for i, d in enumerate(cal_dates)}
    last_idx = len(cal_dates) - 1

    cutoff_60d = cal_dates[-60] if len(cal_dates) >= 60 else cal_dates[0]
    cutoff_20d = cal_dates[-20] if len(cal_dates) >= 20 else cal_dates[0]
    cutoff_5d = cal_dates[-5] if len(cal_dates) >= 5 else cal_dates[0]
    set_60d = set(cal_dates[-60:])
    set_20d = set(cal_dates[-20:])

    years_present = sorted({int(d[:4]) for d in all_trading_dates}) if all_trading_dates else sorted({int(d[:4]) for d in cal_dates})
    latest_year = years_present[-1]

    by_code: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    for r in records:
        by_code[r["code"]].append(r)

    companies_out: List[Dict[str, Any]] = []
    for code, rows in by_code.items():
        rows_sorted = sorted(rows, key=lambda x: (x["trading_date"], x["publish_date"], x["sec_type"]))
        # Name resolution: latest valid zh name wins
        company_en = ""
        name_zh = ""
        for r in rows_sorted:
            if r.get("company_en"):
                company_en = r["company_en"]
            if _is_valid_zh_name(r.get("name_zh", ""), r.get("company_en", "")):
                name_zh = r["name_zh"]
        if not name_zh:
            name_zh = company_en or code

        all_dates_set = {r["trading_date"] for r in rows_sorted}
        first_date = min(all_dates_set)
        last_date = max(all_dates_set)

        days_by_year: Dict[int, set[str]] = defaultdict(set)
        amt_by_year_hkd: Dict[int, float] = defaultdict(float)

        amt_all_hkd = 0.0
        amt_ttm_hkd = 0.0
        amt_60d_hkd = 0.0
        amt_20d_hkd = 0.0
        amt_5d_hkd = 0.0
        shares_all = 0
        shares_cancel = 0
        shares_treasury = 0
        last_amt_hkd = 0.0

        non_a_rows = [r for r in rows_sorted if not _is_a_share_sec(r.get("sec_type", ""))]
        price_basis_rows = non_a_rows if non_a_rows else rows_sorted
        has_a_shares = len(non_a_rows) < len(rows_sorted)

        vwap_all_pairs: List[Tuple[float, int]] = []
        vwap_2026_pairs: List[Tuple[float, int]] = []
        vwap_latest_yr_pairs: List[Tuple[float, int]] = []
        vwap_60d_pairs: List[Tuple[float, int]] = []
        qa_outlier_rows = 0

        for r in rows_sorted:
            td = r["trading_date"]
            yr = int(td[:4])
            days_by_year[yr].add(td)
            fx = fx_rate(r["currency"], fx_to_hkd)
            out_info = _detect_qa_outlier(r)
            if out_info is not None:
                qa_outlier_rows += 1
                eff_nat = float(out_info["eff_amount"])
            else:
                eff_nat = float(r["aggregate_price"] or 0.0)
            amt = eff_nat * fx
            sh = int(r["shares"] or 0)
            amt_by_year_hkd[yr] += amt
            amt_all_hkd += amt
            if td >= ttm_cutoff:
                amt_ttm_hkd += amt
            if td >= cutoff_60d:
                amt_60d_hkd += amt
            if td >= cutoff_20d:
                amt_20d_hkd += amt
            if td >= cutoff_5d:
                amt_5d_hkd += amt
            if td == last_date:
                last_amt_hkd += amt
            shares_all += sh
            c_sh, t_sh = _effective_cancel_treasury(r)
            shares_cancel += c_sh
            shares_treasury += t_sh

        # Price/VWAP stats use non-A-share rows when available, excluding QA outlier rows
        latest_price_row = price_basis_rows[-1]
        last_curr = latest_price_row["currency"] or "HKD"
        same_curr_rows = [r for r in price_basis_rows if (r["currency"] or "HKD") == last_curr]
        clean_price_rows = [r for r in same_curr_rows if _detect_qa_outlier(r) is None]
        if not clean_price_rows:
            clean_price_rows = same_curr_rows

        highs = [float(r["high_price"]) for r in clean_price_rows if r.get("high_price") is not None and r["high_price"] > 0]
        lows = [float(r["low_price"]) for r in clean_price_rows if r.get("low_price") is not None and r["low_price"] > 0]
        if not lows and highs:
            lows = list(highs)
        high_all = round(max(highs), 4) if highs else None
        low_all = round(min(lows), 4) if lows else None

        last_price_date = latest_price_row["trading_date"]
        last_day_price_rows = [
            r for r in clean_price_rows if r["trading_date"] == last_price_date
        ] or [r for r in same_curr_rows if r["trading_date"] == last_price_date]
        lp_highs = [float(r["high_price"]) for r in last_day_price_rows if r.get("high_price") is not None]
        lp_lows = [float(r["low_price"]) for r in last_day_price_rows if r.get("low_price") is not None]
        last_price_high = round(max(lp_highs), 4) if lp_highs else None
        last_price_low = round(min(lp_lows), 4) if lp_lows else last_price_high

        latest_cum_pct: Optional[float] = None
        for r in reversed(price_basis_rows):
            cp = _valid_cum_pct(r.get("cumulative_pct"))
            if cp is not None:
                latest_cum_pct = round(cp, 6)
                break

        for r in price_basis_rows:
            if _detect_qa_outlier(r) is not None:
                continue
            td = r["trading_date"]
            fx = fx_rate(r["currency"], fx_to_hkd)
            amt = float(r["aggregate_price"] or 0.0) * fx
            sh = int(r["shares"] or 0)
            if amt > 0 and sh > 0:
                vwap_all_pairs.append((amt, sh))
                if td.startswith("2026-"):
                    vwap_2026_pairs.append((amt, sh))
                if td.startswith(f"{latest_year}-"):
                    vwap_latest_yr_pairs.append((amt, sh))
                if td >= cutoff_60d:
                    vwap_60d_pairs.append((amt, sh))

        denom_ct = shares_cancel + shares_treasury
        cancel_ratio = round(shares_cancel / denom_ct, 4) if denom_ct > 0 else None

        # Map active dates onto HK trading-date calendar for clean streak & days_since_last
        hk_active_indices: set[int] = set()
        for d in all_dates_set:
            if d in date_to_idx:
                hk_active_indices.add(date_to_idx[d])
            else:
                pos = bisect_right(cal_dates, d) - 1
                if pos >= 0:
                    hk_active_indices.add(pos)
        last_active_idx = max(hk_active_indices) if hk_active_indices else 0
        days_since_last = max(0, last_idx - last_active_idx)
        active_streak = _compute_streak(hk_active_indices, last_idx) if days_since_last == 0 else 0

        item: Dict[str, Any] = {
            "code": code,
            "name_zh": name_zh,
            "company_en": company_en,
            "first_date": first_date,
            "last_date": last_date,
            "days_all": len(all_dates_set),
            "days_2024": len(days_by_year.get(2024, set())),
            "days_2025": len(days_by_year.get(2025, set())),
            "days_2026": len(days_by_year.get(2026, set())),
            "days_60d": len(all_dates_set & set_60d),
            "days_20d": len(all_dates_set & set_20d),
            "amount_all_hkd": round(amt_all_hkd, 2),
            "amount_2024_hkd": round(amt_by_year_hkd.get(2024, 0.0), 2),
            "amount_2025_hkd": round(amt_by_year_hkd.get(2025, 0.0), 2),
            "amount_2026_hkd": round(amt_by_year_hkd.get(2026, 0.0), 2),
            "amount_ttm_hkd": round(amt_ttm_hkd, 2),
            "amount_60d_hkd": round(amt_60d_hkd, 2),
            "amount_20d_hkd": round(amt_20d_hkd, 2),
            "amount_5d_hkd": round(amt_5d_hkd, 2),
            "shares_all": shares_all,
            "shares_cancel": shares_cancel,
            "shares_treasury": shares_treasury,
            "cancel_ratio": cancel_ratio,
            "vwap_all_hkd": _weighted_vwap(vwap_all_pairs),
            "vwap_2026_hkd": _weighted_vwap(vwap_2026_pairs),
            "vwap_60d_hkd": _weighted_vwap(vwap_60d_pairs),
            "high_all": high_all,
            "low_all": low_all,
            "last_price_high": last_price_high,
            "last_price_low": last_price_low,
            "last_amount_hkd": round(last_amt_hkd, 2),
            "last_curr": last_curr,
            "latest_cum_pct": latest_cum_pct,
            "active_streak": active_streak,
            "days_since_last": days_since_last,
            "has_a_shares": has_a_shares,
            "qa_outlier_rows": qa_outlier_rows,
        }
        # Future-proof 2027+ dynamic year keys
        for yr in years_present:
            if yr > 2026:
                item[f"days_{yr}"] = len(days_by_year.get(yr, set()))
                item[f"amount_{yr}_hkd"] = round(amt_by_year_hkd.get(yr, 0.0), 2)
        if latest_year > 2026:
            item[f"vwap_{latest_year}_hkd"] = _weighted_vwap(vwap_latest_yr_pairs)
        companies_out.append(item)

    companies_out.sort(key=lambda c: (-c["amount_ttm_hkd"], -c["amount_all_hkd"], c["code"]))

    return {
        "as_of_trading_date": as_of,
        "as_of_publish_date": latest_publish_date,
        "latest_year": latest_year,
        "years": years_present,
        "total_companies": len(companies_out),
        "total_trading_dates": len(cal_dates),
        "fx_to_hkd": fx_to_hkd,
        "updated_at_hkt": now_hkt_str(),
        "companies": companies_out,
    }


def _aggregate_day_code(rows: Sequence[Dict[str, Any]], fx_to_hkd: Dict[str, float]) -> Dict[str, Any]:
    """Aggregate one company's rows on a single trading date (using effective amount for QA outliers)."""
    non_a = [r for r in rows if not _is_a_share_sec(r.get("sec_type", ""))]
    basis = non_a if non_a else list(rows)

    amt_hkd = 0.0
    shares = 0
    for r in rows:
        fx = fx_rate(r["currency"], fx_to_hkd)
        out_info = _detect_qa_outlier(r)
        eff_nat = float(out_info["eff_amount"]) if out_info is not None else float(r["aggregate_price"] or 0.0)
        amt_hkd += eff_nat * fx
        shares += int(r["shares"] or 0)

    basis_amt_hkd = 0.0
    basis_shares = 0
    basis_amt_native = 0.0
    highs: List[float] = []
    lows: List[float] = []
    cum_pct: Optional[float] = None
    curr = normalize_currency(basis[-1].get("currency") or "HKD")

    for r in basis:
        out_info = _detect_qa_outlier(r)
        r_curr = normalize_currency(r.get("currency") or "HKD")
        fx = fx_rate(r_curr, fx_to_hkd)
        a_nat = float(r["aggregate_price"] or 0.0)
        sh = int(r["shares"] or 0)
        if out_info is None:
            if a_nat > 0 and sh > 0:
                basis_amt_hkd += a_nat * fx
                basis_shares += sh
                if r_curr == curr:
                    basis_amt_native += a_nat
            if r_curr == curr:
                if r.get("high_price") is not None:
                    highs.append(float(r["high_price"]))
                if r.get("low_price") is not None:
                    lows.append(float(r["low_price"]))
        cp = _valid_cum_pct(r.get("cumulative_pct"))
        if cp is not None:
            cum_pct = cp

    vwap_native = round(basis_amt_native / basis_shares, 4) if basis_shares > 0 and basis_amt_native > 0 else None
    vwap_hkd = round(basis_amt_hkd / basis_shares, 4) if basis_shares > 0 and basis_amt_hkd > 0 else None
    high_p = round(max(highs), 4) if highs else None
    low_p = round(min(lows), 4) if lows else high_p

    return {
        "amount_hkd": round(amt_hkd, 2),
        "shares": shares,
        "vwap": vwap_native if vwap_native is not None else vwap_hkd,
        "vwap_hkd": vwap_hkd,
        "high": high_p,
        "low": low_p,
        "curr": curr,
        "cum_pct": round(cum_pct, 6) if cum_pct is not None else None,
    }


def build_daily_changes(
    records: Sequence[Dict[str, Any]],
    all_trading_dates: Sequence[str],
    fx_to_hkd: Dict[str, float],
    lookback_days: int = 30,
) -> Dict[str, Any]:
    """
    Trading-day comparison engine producing 5 mathematically DISJOINT buckets
    for each of the latest `lookback_days` trading dates:
      1. newly_initiated: active on D_t, zero buybacks in D_{t-60}..D_{t-1}
      2. resumed:         active on D_t, zero buybacks in D_{t-5}..D_{t-1}, active in D_{t-60}..D_{t-6}
      3. continuing:      active on D_t, active in D_{t-5}..D_{t-1}
      4. stopped_1d:      inactive on D_t, active on D_{t-1}
      5. paused_regular:  inactive in D_{t-4}..D_t (last active in D_{t-45}..D_{t-5})
                          AND >= 3 buyback days in the 30 trading days ending on last_date
    """
    if not all_trading_dates:
        return {
            "as_of_trading_date": "",
            "dates": [],
            "fx_to_hkd": fx_to_hkd,
            "updated_at_hkt": now_hkt_str(),
            "by_date": {},
        }

    # Pre-group rows by (code, trading_date)
    day_code_rows: Dict[Tuple[str, str], List[Dict[str, Any]]] = defaultdict(list)
    code_names: Dict[str, Tuple[str, str]] = {}
    code_dates_idx: Dict[str, set[int]] = defaultdict(set)
    date_to_idx = {d: i for i, d in enumerate(all_trading_dates)}

    for r in records:
        td = r["trading_date"]
        idx = date_to_idx.get(td)
        if idx is None:
            continue
        code = r["code"]
        day_code_rows[(code, td)].append(r)
        code_dates_idx[code].add(idx)
        en = r.get("company_en") or ""
        zh = r.get("name_zh") or en
        prev = code_names.get(code)
        if prev is None or _is_valid_zh_name(zh, en) or not _is_valid_zh_name(prev[0], prev[1]):
            code_names[code] = (zh, en or (prev[1] if prev else ""))

    day_code_agg: Dict[Tuple[str, str], Dict[str, Any]] = {}
    for key, rows in day_code_rows.items():
        day_code_agg[key] = _aggregate_day_code(rows, fx_to_hkd)

    # Pre-sort indices per code for fast lookup
    code_sorted_indices: Dict[str, List[int]] = {
        c: sorted(idxs) for c, idxs in code_dates_idx.items()
    }

    target_indices = list(range(max(0, len(all_trading_dates) - lookback_days), len(all_trading_dates)))
    target_indices.reverse()  # newest first

    by_date: Dict[str, Any] = {}
    dates_out: List[str] = []

    for t in target_indices:
        d_t = all_trading_dates[t]
        prev_d = all_trading_dates[t - 1] if t > 0 else None
        dates_out.append(d_t)

        newly_initiated: List[Dict[str, Any]] = []
        resumed: List[Dict[str, Any]] = []
        continuing: List[Dict[str, Any]] = []
        stopped_1d: List[Dict[str, Any]] = []
        paused_regular: List[Dict[str, Any]] = []

        total_amount_hkd = 0.0
        active_count = 0

        for code, sorted_idxs in code_sorted_indices.items():
            # Only consider activity on or before t
            # Find indices <= t
            # Fast linear reverse scan since len(sorted_idxs) <= ~750
            prior_idxs = [i for i in sorted_idxs if i < t]
            is_active_t = t in code_dates_idx[code]
            name_zh, company_en = code_names[code]

            if is_active_t:
                active_count += 1
                agg_t = day_code_agg[(code, d_t)]
                total_amount_hkd += agg_t["amount_hkd"]

                last_prev_idx = prior_idxs[-1] if prior_idxs else None
                gap = (t - last_prev_idx) if last_prev_idx is not None else None

                if last_prev_idx is None or gap > 60:
                    is_first = last_prev_idx is None
                    is_new_mandate = False
                    if not is_first and agg_t["cum_pct"] is not None:
                        # Compare against most recent prior non-null cum_pct
                        for pi in reversed(prior_idxs):
                            prev_agg = day_code_agg[(code, all_trading_dates[pi])]
                            if prev_agg["cum_pct"] is not None:
                                if agg_t["cum_pct"] < prev_agg["cum_pct"] - 1e-6:
                                    is_new_mandate = True
                                break
                    newly_initiated.append(
                        {
                            "code": code,
                            "name_zh": name_zh,
                            "company_en": company_en,
                            "is_first_since_2024": is_first,
                            "is_new_mandate": is_new_mandate,
                            "amount_hkd": agg_t["amount_hkd"],
                            "shares": agg_t["shares"],
                            "vwap": agg_t["vwap"],
                            "high": agg_t["high"],
                            "low": agg_t["low"],
                            "curr": agg_t["curr"],
                            "cum_pct": agg_t["cum_pct"],
                        }
                    )
                elif 6 <= gap <= 60:
                    last_prev_date = all_trading_dates[last_prev_idx]
                    resumed.append(
                        {
                            "code": code,
                            "name_zh": name_zh,
                            "company_en": company_en,
                            "gap_days": gap - 1,  # trading days paused between last_prev and D_t
                            "last_prev_date": last_prev_date,
                            "amount_hkd": agg_t["amount_hkd"],
                            "shares": agg_t["shares"],
                            "vwap": agg_t["vwap"],
                            "high": agg_t["high"],
                            "low": agg_t["low"],
                            "curr": agg_t["curr"],
                            "cum_pct": agg_t["cum_pct"],
                        }
                    )
                else:
                    # 1 <= gap <= 5 -> active in D_{t-5}..D_{t-1}
                    last_prev_date = all_trading_dates[last_prev_idx]
                    prev_agg = day_code_agg[(code, last_prev_date)]
                    prev_amt = prev_agg["amount_hkd"]
                    prev_sh = prev_agg["shares"]
                    amt_chg_pct = (
                        round((agg_t["amount_hkd"] - prev_amt) / prev_amt * 100.0, 2)
                        if prev_amt > 0
                        else None
                    )
                    sh_chg_pct = (
                        round((agg_t["shares"] - prev_sh) / prev_sh * 100.0, 2)
                        if prev_sh > 0
                        else None
                    )
                    streak = _compute_streak(code_dates_idx[code], t)
                    continuing.append(
                        {
                            "code": code,
                            "name_zh": name_zh,
                            "company_en": company_en,
                            "prev_date": last_prev_date,
                            "amount_hkd": agg_t["amount_hkd"],
                            "prev_amount_hkd": prev_amt,
                            "amount_chg_pct": amt_chg_pct,
                            "shares": agg_t["shares"],
                            "shares_chg_pct": sh_chg_pct,
                            "vwap": agg_t["vwap"],
                            "high": agg_t["high"],
                            "low": agg_t["low"],
                            "streak": streak,
                            "curr": agg_t["curr"],
                            "cum_pct": agg_t["cum_pct"],
                            "is_accelerating": bool(amt_chg_pct is not None and amt_chg_pct >= 20.0),
                        }
                    )
            else:
                if not prior_idxs:
                    continue
                last_prev_idx = prior_idxs[-1]
                absent_days = t - last_prev_idx  # 1 means active on D_{t-1}

                if absent_days == 1:
                    prev_agg = day_code_agg[(code, all_trading_dates[last_prev_idx])]
                    streak_before = _compute_streak(code_dates_idx[code], last_prev_idx)
                    cum_pct = prev_agg["cum_pct"]
                    if cum_pct is not None and cum_pct >= 0.085:
                        reason_tag = "授權額度逼近 10% 上限"
                    elif streak_before >= 10:
                        reason_tag = f"連買 {streak_before} 日後休整（留意價格／靜默期）"
                    elif streak_before >= 3:
                        reason_tag = f"連買 {streak_before} 日後停手 1 日"
                    else:
                        reason_tag = "較上一交易日停手"
                    stopped_1d.append(
                        {
                            "code": code,
                            "name_zh": name_zh,
                            "company_en": company_en,
                            "prev_date": all_trading_dates[last_prev_idx],
                            "prev_amount_hkd": prev_agg["amount_hkd"],
                            "prev_shares": prev_agg["shares"],
                            "prev_high": prev_agg["high"],
                            "prev_low": prev_agg["low"],
                            "curr": prev_agg["curr"],
                            "cum_pct": cum_pct,
                            "streak_before": streak_before,
                            "reason_tag": reason_tag,
                        }
                    )
                elif 5 <= absent_days <= 45:
                    # Check >= 3 buyback days in the 30 trading days ending on last_prev_idx
                    win_start = max(0, last_prev_idx - 29)
                    recent_30d_days = sum(1 for pi in prior_idxs if win_start <= pi <= last_prev_idx)
                    if recent_30d_days >= 3:
                        last_date_s = all_trading_dates[last_prev_idx]
                        last_agg = day_code_agg[(code, last_date_s)]
                        latest_cum_pct = last_agg["cum_pct"]
                        if latest_cum_pct is not None and latest_cum_pct >= 0.085:
                            reason_tag = "授權額度逼近 10% 上限"
                        else:
                            reason_tag = f"連續停手 {absent_days} 個交易日（留意業績靜默期／價格溢價）"
                        paused_regular.append(
                            {
                                "code": code,
                                "name_zh": name_zh,
                                "company_en": company_en,
                                "last_date": last_date_s,
                                "days_paused": absent_days,
                                "recent_30d_days": recent_30d_days,
                                "last_amount_hkd": last_agg["amount_hkd"],
                                "last_high": last_agg["high"],
                                "last_low": last_agg["low"],
                                "curr": last_agg["curr"],
                                "latest_cum_pct": latest_cum_pct,
                                "reason_tag": reason_tag,
                            }
                        )

        # Deterministic sort orders
        newly_initiated.sort(key=lambda x: (-x["amount_hkd"], x["code"]))
        resumed.sort(key=lambda x: (-x["amount_hkd"], -x["gap_days"], x["code"]))
        continuing.sort(key=lambda x: (-x["amount_hkd"], x["code"]))
        stopped_1d.sort(key=lambda x: (-x["prev_amount_hkd"], x["code"]))
        paused_regular.sort(key=lambda x: (-x["recent_30d_days"], -x["last_amount_hkd"], x["code"]))

        # Enforce zero overlap invariant across all 5 buckets
        sets = [
            {x["code"] for x in newly_initiated},
            {x["code"] for x in resumed},
            {x["code"] for x in continuing},
            {x["code"] for x in stopped_1d},
            {x["code"] for x in paused_regular},
        ]
        total_union = set().union(*sets)
        if len(total_union) != sum(len(s) for s in sets):
            raise AssertionError(f"Bucket overlap detected on trading date {d_t}!")

        by_date[d_t] = {
            "trading_date": d_t,
            "prev_trading_date": prev_d,
            "summary": {
                "active_count": active_count,
                "newly_initiated": len(newly_initiated),
                "resumed": len(resumed),
                "continuing": len(continuing),
                "stopped_1d": len(stopped_1d),
                "paused_regular": len(paused_regular),
                "total_amount_hkd": round(total_amount_hkd, 2),
            },
            "newly_initiated": newly_initiated,
            "resumed": resumed,
            "continuing": continuing,
            "stopped_1d": stopped_1d,
            "paused_regular": paused_regular,
        }

    return {
        "as_of_trading_date": all_trading_dates[-1],
        "dates": dates_out,
        "fx_to_hkd": fx_to_hkd,
        "updated_at_hkt": now_hkt_str(),
        "by_date": by_date,
    }


def write_sqlite_db(
    db_path: Path,
    reports_meta: Sequence[Dict[str, Any]],
    records: Sequence[Dict[str, Any]],
    companies_summary: Dict[str, Any],
    sync_meta: Dict[str, Any],
) -> None:
    """Export normalized 2024-present buyback dataset into SQLite."""
    db_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = db_path.with_suffix(db_path.suffix + ".tmp")
    if tmp_path.exists():
        tmp_path.unlink()

    conn = sqlite3.connect(str(tmp_path))
    try:
        cur = conn.cursor()
        cur.executescript(
            """
            PRAGMA journal_mode=OFF;
            PRAGMA synchronous=OFF;

            CREATE TABLE reports (
                publish_date TEXT PRIMARY KEY,
                target_trading_date TEXT,
                source_url TEXT,
                sha256 TEXT,
                file_size_bytes INTEGER,
                total_official_rows INTEGER,
                kept_rows_ge_2024 INTEGER
            );

            CREATE TABLE buyback_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                trading_date TEXT NOT NULL,
                publish_date TEXT NOT NULL,
                code TEXT NOT NULL,
                name_zh TEXT,
                company_en TEXT,
                name_matched INTEGER,
                sec_type TEXT,
                shares INTEGER,
                high_price REAL,
                low_price REAL,
                aggregate_price REAL,
                currency TEXT,
                method TEXT,
                total_repurchased INTEGER,
                for_cancellation INTEGER,
                for_treasury INTEGER,
                cumulative_shares TEXT,
                cumulative_pct REAL
            );

            CREATE TABLE companies (
                code TEXT PRIMARY KEY,
                name_zh TEXT,
                company_en TEXT,
                first_date TEXT,
                last_date TEXT,
                days_all INTEGER,
                days_2024 INTEGER,
                days_2025 INTEGER,
                days_2026 INTEGER,
                days_60d INTEGER,
                days_20d INTEGER,
                amount_all_hkd REAL,
                amount_2024_hkd REAL,
                amount_2025_hkd REAL,
                amount_2026_hkd REAL,
                amount_ttm_hkd REAL,
                amount_60d_hkd REAL,
                amount_20d_hkd REAL,
                amount_5d_hkd REAL,
                shares_all INTEGER,
                shares_cancel INTEGER,
                shares_treasury INTEGER,
                cancel_ratio REAL,
                vwap_all_hkd REAL,
                vwap_2026_hkd REAL,
                vwap_60d_hkd REAL,
                high_all REAL,
                low_all REAL,
                last_price_high REAL,
                last_price_low REAL,
                last_amount_hkd REAL,
                last_curr TEXT,
                latest_cum_pct REAL,
                active_streak INTEGER,
                days_since_last INTEGER,
                has_a_shares INTEGER,
                qa_outlier_rows INTEGER
            );

            CREATE TABLE sync_meta (
                key TEXT PRIMARY KEY,
                value TEXT
            );
            """
        )

        cur.executemany(
            """
            INSERT OR REPLACE INTO reports (
                publish_date, target_trading_date, source_url, sha256,
                file_size_bytes, total_official_rows, kept_rows_ge_2024
            ) VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            [
                (
                    m.get("publish_date"),
                    m.get("target_trading_date"),
                    m.get("source_url"),
                    m.get("sha256"),
                    m.get("file_size_bytes"),
                    m.get("total_official_rows"),
                    m.get("kept_rows_ge_2024"),
                )
                for m in reports_meta
            ],
        )

        cur.executemany(
            """
            INSERT INTO buyback_records (
                trading_date, publish_date, code, name_zh, company_en, name_matched,
                sec_type, shares, high_price, low_price, aggregate_price, currency,
                method, total_repurchased, for_cancellation, for_treasury,
                cumulative_shares, cumulative_pct
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [
                (
                    r["trading_date"],
                    r["publish_date"],
                    r["code"],
                    r["name_zh"],
                    r["company_en"],
                    1 if r.get("name_matched") else 0,
                    r["sec_type"],
                    r["shares"],
                    r["high_price"],
                    r["low_price"],
                    r["aggregate_price"],
                    r["currency"],
                    r["method"],
                    r.get("total_repurchased"),
                    r["for_cancellation"],
                    r["for_treasury"],
                    str(r["cumulative_shares"]) if r["cumulative_shares"] is not None else None,
                    r["cumulative_pct"],
                )
                for r in records
            ],
        )

        cur.executemany(
            """
            INSERT OR REPLACE INTO companies (
                code, name_zh, company_en, first_date, last_date,
                days_all, days_2024, days_2025, days_2026, days_60d, days_20d,
                amount_all_hkd, amount_2024_hkd, amount_2025_hkd, amount_2026_hkd,
                amount_ttm_hkd, amount_60d_hkd, amount_20d_hkd, amount_5d_hkd,
                shares_all, shares_cancel, shares_treasury, cancel_ratio,
                vwap_all_hkd, vwap_2026_hkd, vwap_60d_hkd,
                high_all, low_all, last_price_high, last_price_low,
                last_amount_hkd, last_curr, latest_cum_pct,
                active_streak, days_since_last, has_a_shares, qa_outlier_rows
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [
                (
                    c["code"], c["name_zh"], c["company_en"], c["first_date"], c["last_date"],
                    c["days_all"], c["days_2024"], c["days_2025"], c["days_2026"], c["days_60d"], c["days_20d"],
                    c["amount_all_hkd"], c["amount_2024_hkd"], c["amount_2025_hkd"], c["amount_2026_hkd"],
                    c["amount_ttm_hkd"], c["amount_60d_hkd"], c["amount_20d_hkd"], c["amount_5d_hkd"],
                    c["shares_all"], c["shares_cancel"], c["shares_treasury"], c["cancel_ratio"],
                    c["vwap_all_hkd"], c["vwap_2026_hkd"], c["vwap_60d_hkd"],
                    c["high_all"], c["low_all"], c["last_price_high"], c["last_price_low"],
                    c["last_amount_hkd"], c["last_curr"], c["latest_cum_pct"],
                    c["active_streak"], c["days_since_last"], 1 if c.get("has_a_shares") else 0,
                    int(c.get("qa_outlier_rows") or 0),
                )
                for c in (companies_summary.get("companies") or [])
            ],
        )

        cur.executemany(
            "INSERT OR REPLACE INTO sync_meta (key, value) VALUES (?, ?)",
            [(str(k), json.dumps(v, ensure_ascii=False) if not isinstance(v, str) else v) for k, v in sync_meta.items()],
        )

        cur.executescript(
            """
            CREATE INDEX idx_buyback_tdate ON buyback_records(trading_date);
            CREATE INDEX idx_buyback_code ON buyback_records(code);
            CREATE INDEX idx_buyback_code_tdate ON buyback_records(code, trading_date);
            CREATE INDEX idx_buyback_pdate ON buyback_records(publish_date);
            """
        )
        conn.commit()
    finally:
        conn.close()

    tmp_path.replace(db_path)


def write_all_static_history_outputs(
    data_dir: Path,
    records: Sequence[Dict[str, Any]],
    fx_to_hkd: Dict[str, float],
    fx_updated_at: str,
    latest_publish_date: str,
    change_lookback_days: int = 30,
) -> Dict[str, Any]:
    """Write history_{year}.json, history_index.json, companies_summary.json, daily_changes.json."""
    data_dir.mkdir(parents=True, exist_ok=True)
    all_trading_dates = sorted({r["trading_date"] for r in records})
    hk_trading_dates = _compute_hk_trading_dates(records)
    years = sorted({int(d[:4]) for d in all_trading_dates}) if all_trading_dates else []

    shards_meta: List[Dict[str, Any]] = []
    for yr in years:
        shard = build_year_shard(yr, records)
        shard_filename = f"history_{yr}.json"
        shard_path = data_dir / shard_filename
        encoded = json.dumps(shard, ensure_ascii=False, separators=(",", ":"))
        shard_path.write_text(encoded, encoding="utf-8")
        yr_dates = sorted({row[0] for row in shard["rows"]})
        shards_meta.append(
            {
                "year": yr,
                "file": shard_filename,
                "records": len(shard["rows"]),
                "trading_dates": len(yr_dates),
                "min_date": yr_dates[0] if yr_dates else "",
                "max_date": yr_dates[-1] if yr_dates else "",
                "size_bytes": shard_path.stat().st_size,
            }
        )

    companies_summary = build_companies_summary(
        records=records,
        all_trading_dates=all_trading_dates,
        fx_to_hkd=fx_to_hkd,
        latest_publish_date=latest_publish_date,
        hk_trading_dates=hk_trading_dates,
    )
    cs_path = data_dir / "companies_summary.json"
    cs_path.write_text(
        json.dumps(companies_summary, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    daily_changes = build_daily_changes(
        records=records,
        all_trading_dates=hk_trading_dates,
        fx_to_hkd=fx_to_hkd,
        lookback_days=change_lookback_days,
    )
    dc_path = data_dir / "daily_changes.json"
    dc_path.write_text(
        json.dumps(daily_changes, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    qa_outliers_list: List[Dict[str, Any]] = []
    for r in records:
        out_info = _detect_qa_outlier(r)
        if out_info is not None:
            qa_outliers_list.append(out_info)
    qa_outliers_list.sort(key=lambda x: (x["trading_date"], x["code"]), reverse=True)
    qa_payload = {
        "as_of_trading_date": hk_trading_dates[-1] if hk_trading_dates else "",
        "count": len(qa_outliers_list),
        "updated_at_hkt": now_hkt_str(),
        "outliers": qa_outliers_list,
    }
    qa_path = data_dir / "qa_outliers.json"
    qa_path.write_text(
        json.dumps(qa_payload, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    updated_at = now_hkt_str()
    history_index = {
        "schema_version": 1,
        "min_trading_date": hk_trading_dates[0] if hk_trading_dates else "",
        "max_trading_date": hk_trading_dates[-1] if hk_trading_dates else "",
        "latest_publish_date": latest_publish_date,
        "total_records": len(records),
        "total_companies": companies_summary["total_companies"],
        "total_trading_dates": len(hk_trading_dates),
        "total_all_market_dates": len(all_trading_dates),
        "qa_outliers_count": len(qa_outliers_list),
        "all_trading_dates": hk_trading_dates,
        "shards": shards_meta,
        "fx_to_hkd": fx_to_hkd,
        "fx_updated_at": fx_updated_at,
        "updated_at_hkt": updated_at,
    }
    hi_path = data_dir / "history_index.json"
    hi_path.write_text(
        json.dumps(history_index, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    return {
        "history_index": history_index,
        "companies_summary": companies_summary,
        "daily_changes": daily_changes,
        "qa_outliers": qa_payload,
        "shards_meta": shards_meta,
    }


def load_all_shards_from_dir(data_dir: Path) -> Tuple[List[Dict[str, Any]], List[int]]:
    """Load existing history_{year}.json shards referenced by history_index.json."""
    hi_path = data_dir / "history_index.json"
    if not hi_path.exists():
        return [], []
    index = json.loads(hi_path.read_text(encoding="utf-8"))
    years: List[int] = []
    all_records: List[Dict[str, Any]] = []
    for sh in index.get("shards") or []:
        fname = sh.get("file")
        yr = sh.get("year")
        if not fname:
            continue
        p = data_dir / fname
        if not p.exists():
            continue
        shard = json.loads(p.read_text(encoding="utf-8"))
        all_records.extend(load_year_shard(shard))
        if yr is not None:
            years.append(int(yr))
    return all_records, sorted(set(years))
