import SwiftUI

struct QASummarySheet: View {
    let report: BuybackReportResult
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("官方檔案來源") {
                    kvRow("登載日", report.publishDate)
                    kvRow("目標交易日", report.targetTradingDate)
                    kvRow("中文 Excel 檔名", report.xlsxFilename)
                    kvRow("官方原始檔大小", "\(BuybackFormatter.formatInt(report.rawBytes.count)) bytes")
                    kvRow("SHA256", String(report.sha256.prefix(20)) + "…")
                    Link("開啟港交所官方原始連結", destination: report.sourceURL)
                }

                Section("紀錄統計與日期分布") {
                    kvRow("官方全部資料列", "\(report.allRecords.count) 筆")
                    kvRow("目標交易日紀錄", "\(report.targetRecords.count) 筆")
                    kvRow("目標交易日唯一股號", "\(report.targetUniqueCodes) 隻")
                    kvRow("補報紀錄（已保留於官方原始欄位）", "\(report.lateRecords.count) 筆")
                    ForEach(report.dateDistribution, id: \.date) { item in
                        kvRow("交易日 \(item.date)", "\(item.count) 筆")
                    }
                }

                Section("QA 自動核對結果") {
                    kvRow("繁中名稱缺口", "\(report.qa.missingZhNames) 筆")
                    kvRow("最高價 ≥ 最低價異常", "\(report.qa.highLtLowErrors) 筆")
                    kvRow("VWAP 範圍例外", "\(report.qa.vwapExceptionCount) 筆")
                    if report.qa.vwapExceptionCount > 0 {
                        Text(report.qa.vwapExceptionNotes)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    kvRow("註銷＋庫存核對失敗", "\(report.qa.cancelTreasuryFailed) 筆")
                    kvRow("註銷＋庫存可核對紀錄", "\(report.qa.cancelTreasuryCheckable) 筆")
                    kvRow("註銷／庫存空白紀錄", "\(report.qa.cancelTreasuryBlank) 筆")
                    kvRow("百分比格式異常", "\(report.qa.pctFormatAnomaly) 筆")
                    kvRow("匯出結構", "3 分頁 · A:M 共 13 欄 · 原幣 #,##0 · 股價 #,##0.00")
                }
            }
            .navigationTitle("來源與說明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func kvRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(key)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .multilineTextAlignment(.trailing)
        }
    }
}
