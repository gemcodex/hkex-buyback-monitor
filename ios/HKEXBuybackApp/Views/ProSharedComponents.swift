import SwiftUI

enum ProFormat {
    static func moneyMillions(_ value: Double?, currency: String) -> String {
        guard let value, value.isFinite else { return "—" }
        let unit = BuybackFormatter.currencyUnitZh(currency)
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        if absVal >= 100_000 {
            return String(format: "%@%.2f 千億%@", sign, absVal / 100_000.0, unit)
        } else if absVal >= 100 {
            return String(format: "%@%.1f 億%@", sign, absVal / 100.0, unit)
        } else {
            return String(format: "%@%.1f 百萬%@", sign, absVal, unit)
        }
    }

    static func moneyHKD(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        if absVal >= 100_000_000 {
            return String(format: "%@%.2f 億港元", sign, absVal / 100_000_000.0)
        } else if absVal >= 10_000 {
            return String(format: "%@%.1f 萬港元", sign, absVal / 10_000.0)
        } else {
            return "\(sign)\(BuybackFormatter.formatInt(Int(absVal.rounded()))) 港元"
        }
    }

    static func priceHKD(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return "\(BuybackFormatter.formatPrice(value)) 港元"
    }

    static func quotePrice(_ value: Double?, currency: String) -> String {
        guard let value, value.isFinite else { return "—" }
        let c = currency.uppercased()
        let prefix = (c == "CNY" || c == "RMB") ? "CNY " : "HKD "
        return "\(prefix)\(BuybackFormatter.formatPrice(value))"
    }

    static func pct(_ value: Double?, decimals: Int = 2, showSign: Bool = false) -> String {
        guard let value, value.isFinite else { return "—" }
        let sign = (showSign && value > 0) ? "+" : ""
        return "\(sign)\(String(format: "%.\(decimals)f%%", value))"
    }

    static func multiple(_ value: Double?) -> String {
        guard let value, value.isFinite, value > 0 else { return "—" }
        return String(format: "%.1fx", value)
    }

    static func ratioPct(_ ratio: Double?, decimals: Int = 2) -> String {
        guard let ratio, ratio.isFinite else { return "—" }
        return String(format: "%.\(decimals)f%%", ratio * 100.0)
    }

    static func hkexSearchURL(code: String) -> URL {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let code5 = trimmed.count < 5 ? String(repeating: "0", count: 5 - trimmed.count) + trimmed : trimmed
        return URL(string: "https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh&stockCode=\(code5)")!
    }
}

struct ProLockedBanner: View {
    let title: String
    let subtitle: String
    let onUpgrade: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .font(.headline)
                    .foregroundColor(.orange)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
            }
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(action: onUpgrade) {
                Label("升級 Pro・每月 18 港元（7 日免費試用）", systemImage: "lock.open.fill")
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(14)
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.orange.opacity(0.32), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct RedLineChip: View {
    let label: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 9))
            Text(label)
                .font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Color.red.opacity(0.12))
        .foregroundColor(.red)
        .clipShape(Capsule())
    }
}

struct TagPill: View {
    let text: String
    var color: Color = .secondary
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(filled ? color : color.opacity(0.14))
            .foregroundColor(filled ? .white : color)
            .clipShape(Capsule())
    }
}

struct CompactKVRow: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct DisclaimerFooterCard: View {
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("數據來源及口徑聲明")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            Text(compact
                 ? "回購明細源自港交所官方主板日報；5 年財務報表為 Tier-2 結構化財報，待核實港交所年報原件頁碼。股息稅率採香港直接持有口徑（港股 0%、H股及紅籌 10%），僅供研究參考。"
                 : "每日與歷史股份回購交易數據均採自港交所官方主板披露報表（SRRPT）。五年損益表、資產負債表及現金流量表屬 Tier-2 結構化財報，待核實港交所年報原件頁碼。所有金額均以港元或原幣文字單位標示，稅後股東回報按香港直接持有口徑計算（非 H 股 0%，H 股及紅籌股 10%）。本應用程式不構成任何投資建議。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
