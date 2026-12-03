import SwiftUI

struct BuybackDetailSheet: View {
    let record: BuybackRecord
    var quote: LiveStockQuote? = nil
    var buybackMcapRatio: Double? = nil
    @Environment(\.dismiss) private var dismiss

    private var unit: String {
        BuybackFormatter.currencyUnitZh(record.currency)
    }

    private var liveRows: [(String, String)] {
        guard let q = quote else {
            return [("即時股價與市值", "連線更新中…")]
        }
        let sym = q.currency.uppercased() == "CNY" ? "¥" : "HK$"
        let sign = q.changePct >= 0 ? "+" : ""
        let ratioStr = buybackMcapRatio.map {
            String(format: "%.2f bps（%.4f%%）", $0 * 10000.0, $0 * 100.0)
        } ?? "—"
        return [
            ("即時股價", "\(sym)\(BuybackFormatter.formatPrice(q.price)) (\(sign)\(String(format: "%.2f%%", q.changePct)))"),
            ("即時總市值", BuybackFormatter.formatMktCapYi(q.totalMktCapYi, currency: q.currency)),
            ("港股流通市值", BuybackFormatter.formatMktCapYi(q.hkMktCapYi, currency: q.currency)),
            ("當日回購佔即時總市值", ratioStr),
            ("報價更新時間", q.quoteTime),
        ]
    }

    private var rows: [(String, String)] {
        let cumSharesDisplay: String
        if let n = record.cumulativeSharesInt {
            cumSharesDisplay = "\(BuybackFormatter.formatInt(n)) 股"
        } else if let txt = record.cumulativeSharesText {
            cumSharesDisplay = txt
        } else {
            cumSharesDisplay = "—"
        }

        let vwapDisplay = record.vwap.map { String(format: "%.4f %@", $0, unit) } ?? "—"

        return [
            ("五位文字股號", record.code),
            ("官方核實繁體中文名稱", record.nameZh),
            ("官方英文名稱", record.companyEn),
            ("交易日期", record.tradingDateISO),
            ("證券類別", record.secType),
            ("累計回購佔授權決議日股本比例", BuybackFormatter.formatPct(record.cumulativePct)),
            ("回購總代價原幣（整數顯示）", "\(BuybackFormatter.formatRoundedAmount(record.aggregatePrice)) \(unit)"),
            ("回購股數", "\(BuybackFormatter.formatInt(record.shares)) 股"),
            ("最高價", "\(BuybackFormatter.formatPrice(record.highPrice)) \(unit)"),
            ("最低價", "\(BuybackFormatter.formatPrice(record.lowPrice)) \(unit)"),
            ("推算均價（VWAP）", vwapDisplay),
            ("幣種", record.currency),
            ("回購方式", record.method),
            ("擬註銷股數", BuybackFormatter.formatInt(record.forCancellation)),
            ("庫存股數", BuybackFormatter.formatInt(record.forTreasury)),
            ("授權下累計回購股數", cumSharesDisplay),
        ]
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(liveRows, id: \.0) { label, value in
                        HStack(alignment: .top, spacing: 12) {
                            Text(label)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(value)
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } header: {
                    Text("即時股價與市值對照")
                }

                Section {
                    ForEach(rows, id: \.0) { label, value in
                        HStack(alignment: .top, spacing: 12) {
                            Text(label)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(value)
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } header: {
                    Text("標準 13 欄中文翻譯明細")
                }
            }
            .navigationTitle("\(record.code) \(record.nameZh)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
