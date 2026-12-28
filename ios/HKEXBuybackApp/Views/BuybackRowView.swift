import SwiftUI

struct BuybackRowView: View {
    let record: BuybackRecord
    var quote: LiveStockQuote? = nil
    var buybackMcapRatio: Double? = nil
    var isDelisted: Bool = false
    var isWatched: Bool = false
    var onToggleWatch: (() -> Void)? = nil

    private var priceRangeText: String {
        guard let hi = record.highPrice else { return "—" }
        let lo = record.lowPrice ?? hi
        let prefix = ProFormat.currencyCodePrefix(record.currency)
        if hi == lo {
            return "\(prefix)\(BuybackFormatter.formatPrice(hi))"
        }
        return "\(prefix)\(BuybackFormatter.formatPrice(lo)) – \(BuybackFormatter.formatPrice(hi))"
    }

    private var livePriceText: String {
        guard let q = quote else { return "載入中…" }
        let prefix = ProFormat.currencyCodePrefix(q.currency)
        let sign = q.changePct > 0 ? "+" : ""
        return "\(prefix)\(BuybackFormatter.formatPrice(q.price)) (\(sign)\(String(format: "%.2f%%", q.changePct)))"
    }

    private var liveRatioText: String {
        guard let r = buybackMcapRatio else { return "—" }
        let bps = r * 10000.0
        return bps >= 100 ? String(format: "%.2f%%", r * 100.0) : String(format: "%.2f bps", bps)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(record.code)
                            .font(.caption.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color("AccentColor").opacity(0.14))
                            .foregroundColor(Color("AccentColor"))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                        Text(record.nameZh)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if let onToggleWatch {
                            Button(action: onToggleWatch) {
                                Image(systemName: isWatched ? "star.fill" : "star")
                                    .font(.caption)
                                    .foregroundColor(isWatched ? .orange : .secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 6) {
                        Text(record.currency)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(record.currency == "RMB" ? Color.orange.opacity(0.16) : Color.secondary.opacity(0.12))
                            .foregroundColor(record.currency == "RMB" ? .orange : .secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))

                        if record.isAShare {
                            TagPill(text: "A股", color: .orange)
                        }

                        if isDelisted {
                            TagPill(text: "已退市", color: .secondary)
                        }

                        Text(record.secType)
                            .font(.caption2.weight(.medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12))
                            .foregroundStyle(.secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            .lineLimit(1)

                        Text(record.disposeSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(BuybackFormatter.compactMoney(record.aggregatePrice, currency: record.currency))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)

                    Text("累計 \(BuybackFormatter.formatPct(record.cumulativePct))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundColor(.orange)
                }
            }

            HStack(spacing: 0) {
                metricColumn(title: "即時股價", value: livePriceText)
                Spacer()
                metricColumn(
                    title: "即時總市值",
                    value: BuybackFormatter.formatMktCapYi(quote?.totalMktCapYi, currency: quote?.currency ?? "HKD")
                )
                Spacer()
                metricColumn(title: "佔現時市值", value: liveRatioText, align: .trailing)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            HStack(spacing: 0) {
                metricColumn(title: "回購股數", value: "\(BuybackFormatter.formatInt(record.shares)) 股")
                Spacer()
                metricColumn(title: "價格區間", value: priceRangeText)
                Spacer()
                metricColumn(title: "原幣總代價", value: "\(ProFormat.currencyCodePrefix(record.currency))\(BuybackFormatter.formatRoundedAmount(record.aggregatePrice))", align: .trailing)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func metricColumn(title: String, value: String, align: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: align, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
    }
}
