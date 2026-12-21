"""Verification tests for the 3-sheet Chinese HKEX buyback Excel workbook with AutoFilter sorting."""

import io
import json
import sys
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))
import buyback_engine as eng  # noqa: E402

EXPECTED_SHEETS = ["完整回購資料", "按累計比例排序", "按原幣回購金額排序"]


def verify_local_dataset() -> None:
    xls_dir = ROOT / "pwa" / "public" / "data" / "xls"
    reports_dir = ROOT / "pwa" / "public" / "data" / "reports"
    xls_files = sorted(xls_dir.glob("*.xls"))
    assert xls_files, f"No local .xls fixtures found in {xls_dir}"

    for xls_path in xls_files:
        pub_date = xls_path.stem
        report_json = reports_dir / f"{pub_date}.json"
        stock_names = {}
        if report_json.exists():
            data = json.loads(report_json.read_text(encoding="utf-8"))
            for rec in data.get("records", []) + data.get("late_records", []):
                if rec.get("name_matched") and rec.get("code") and rec.get("name_zh"):
                    stock_names[rec["code"]] = rec["name_zh"]

        report = eng.parse_official_xls(
            raw_bytes=xls_path.read_bytes(),
            publish_date=pub_date,
            source_url=eng.build_report_url(pub_date),
            stock_names=stock_names,
        )
        out_bytes = eng.export_analysis_xlsx(report, price_decimals=2)
        wb = openpyxl.load_workbook(io.BytesIO(out_bytes), data_only=False)

        assert wb.sheetnames == EXPECTED_SHEETS, (
            f"{pub_date}: sheet names mismatch {wb.sheetnames} != {EXPECTED_SHEETS}"
        )

        expected_rows = 5 + len(report.target_records)
        expected_filter = f"A5:M{max(5, expected_rows)}"
        for sheet_name in EXPECTED_SHEETS:
            ws = wb[sheet_name]
            assert ws.max_row == expected_rows, f"{pub_date}/{sheet_name}: max_row {ws.max_row} != {expected_rows}"
            assert ws.max_column == 13, f"{pub_date}/{sheet_name}: max_column {ws.max_column} != 13"
            assert ws.freeze_panes == "D6", f"{pub_date}/{sheet_name}: freeze_panes {ws.freeze_panes} != 'D6'"
            assert ws.auto_filter.ref == expected_filter, (
                f"{pub_date}/{sheet_name}: auto_filter {ws.auto_filter.ref} != {expected_filter}"
            )
            if len(report.target_records) > 0:
                assert ws.cell(6, 1).number_format == "0.0000%"
                assert ws.cell(6, 2).number_format == "@"
                assert ws.cell(6, 4).number_format == "#,##0"
                assert ws.cell(6, 6).number_format == "#,##0.00"
                assert ws.cell(6, 7).number_format == "#,##0.00"

        # Verify descending sort order on Sheet 2 (按累計比例排序)
        ws_pct = wb["按累計比例排序"]
        pcts = [ws_pct.cell(r, 1).value for r in range(6, expected_rows + 1)]
        non_null_pcts = [p for p in pcts if p is not None]
        assert non_null_pcts == sorted(non_null_pcts, reverse=True), f"{pub_date}: 按累計比例排序 not descending"
        # None values must come after non-null values
        seen_none = False
        for p in pcts:
            if p is None:
                seen_none = True
            else:
                assert not seen_none, f"{pub_date}: non-null pct appeared after blank in 按累計比例排序"

        # Verify currency group + descending amount sort on Sheet 3 (按原幣回購金額排序)
        ws_amt = wb["按原幣回購金額排序"]
        amt_keys = [
            (
                eng._currency_rank(ws_amt.cell(r, 8).value),
                -(float(ws_amt.cell(r, 4).value or 0.0)),
                str(ws_amt.cell(r, 2).value),
            )
            for r in range(6, expected_rows + 1)
        ]
        assert amt_keys == sorted(amt_keys), f"{pub_date}: 按原幣回購金額排序 sort order invalid"

    print(f"PASS: Verified 3-sheet Chinese Excel + AutoFilter sorting across {len(xls_files)} local datasets!")


if __name__ == "__main__":
    verify_local_dataset()
