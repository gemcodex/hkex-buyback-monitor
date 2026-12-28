import Foundation

enum BuybackSortTab: String, CaseIterable, Identifiable {
    case byAmount = "按原幣金額"
    case byMcapPct = "按佔市值比"
    case byPct = "按累計比例"
    case officialOrder = "完整資料"

    var id: String { rawValue }
}

struct LiveStockQuote: Hashable {
    let code: String
    let price: Double
    let prevClose: Double?
    let changePct: Double
    let hkMktCapYi: Double?
    let totalMktCapYi: Double?
    let currency: String
    let quoteTime: String
}

struct BuybackRecord: Identifiable, Hashable {
    let id = UUID()
    let rowIndex: Int
    let companyEn: String
    let code: String              // 5-digit zero-padded string, e.g. "09992"
    let nameZh: String
    let nameMatched: Bool
    let secType: String
    let tradingDate: String       // "YYYY/MM/DD"
    let shares: Int?
    let highPrice: Double?
    let lowPrice: Double?
    let aggregatePrice: Double?
    let currency: String          // "HKD", "RMB", etc.
    let method: String
    let totalRepurchased: Int?
    let forCancellation: Int?
    let forTreasury: Int?
    let cumulativeSharesInt: Int?
    let cumulativeSharesText: String? // e.g. "Note 1 & 2"
    let cumulativePct: Double?    // Already divided by 100 (e.g. 0.010329)

    var tradingDateISO: String {
        tradingDate.replacingOccurrences(of: "/", with: "-")
    }

    var vwap: Double? {
        guard let agg = aggregatePrice, let sh = shares, sh > 0 else { return nil }
        return agg / Double(sh)
    }

    var disposeSummary: String {
        let c = forCancellation ?? 0
        let t = forTreasury ?? 0
        if c > 0 && t > 0 { return "註銷+庫存" }
        if c > 0 { return "擬註銷" }
        if t > 0 { return "庫存股" }
        return "未列明"
    }

    var isAShare: Bool {
        let s = secType.uppercased()
        let m = method.lowercased()
        return s.contains("A SHARE")
            || s.contains("DOMESTIC")
            || m.contains("shanghai")
            || m.contains("shenzhen")
            || m.contains("chinext")
            || m.contains("star market")
    }
}

struct CurrencySummary: Identifiable {
    let currency: String
    let count: Int
    let uniqueCodes: Int
    let totalAmount: Double
    let totalShares: Int

    var id: String { currency }
}

struct BuybackQAReport {
    let missingZhNames: Int
    let highLtLowErrors: Int
    let vwapExceptionCount: Int
    let vwapExceptionNotes: String
    let cancelTreasuryFailed: Int
    let cancelTreasuryCheckable: Int
    let cancelTreasuryBlank: Int
    let pctFormatAnomaly: Int

    var hasAnyNotice: Bool {
        missingZhNames > 0 ||
        highLtLowErrors > 0 ||
        vwapExceptionCount > 0 ||
        cancelTreasuryFailed > 0 ||
        pctFormatAnomaly > 0
    }
}

struct BuybackReportResult {
    let publishDate: String          // "YYYY-MM-DD"
    let targetTradingDate: String    // "YYYY-MM-DD"
    let sourceURL: URL
    let rawBytes: Data
    let sha256: String
    let officialRows: [[String?]]
    let allRecords: [BuybackRecord]
    let targetRecords: [BuybackRecord]
    let lateRecords: [BuybackRecord]
    let sortedByPct: [BuybackRecord]
    let sortedByAmount: [BuybackRecord]
    let dateDistribution: [(date: String, count: Int)]
    let currencyTotals: [CurrencySummary]
    let qa: BuybackQAReport

    var targetUniqueCodes: Int {
        Set(targetRecords.map(\.code)).count
    }

    var xlsxFilename: String {
        "HKEX_股份回購分析_登載日_\(publishDate)_交易日_\(targetTradingDate).xlsx"
    }

    var xlsFilename: String {
        let compact = publishDate.replacingOccurrences(of: "-", with: "")
        return "HKEX_官方主板回購_登載日_\(publishDate)_交易日_\(targetTradingDate)_SRRPT\(compact).xls"
    }

    func currencySummary(for code: String) -> CurrencySummary? {
        currencyTotals.first { $0.currency.uppercased() == code.uppercased() }
    }
}

enum BuybackFormatter {
    static func currencyUnitZh(_ currency: String) -> String {
        switch currency.uppercased() {
        case "HKD": return "港元"
        case "RMB", "CNY": return "元人民幣"
        case "USD": return "美元"
        case "GBP": return "英鎊"
        case "EUR": return "歐元"
        case "MYR": return "馬幣"
        default: return currency
        }
    }

    static func compactMoney(_ amount: Double?, currency: String) -> String {
        guard let amount else { return "—" }
        let unit = currencyUnitZh(currency)
        if amount >= 100_000_000 {
            return String(format: "%.2f 億%@", amount / 100_000_000, unit)
        } else if amount >= 10_000 {
            return String(format: "%.1f 萬%@", amount / 10_000, unit)
        } else {
            return "\(formatInt(Int(amount.rounded()))) \(unit)"
        }
    }

    static func formatInt(_ value: Int?) -> String {
        guard let value else { return "—" }
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 0
        nf.locale = Locale(identifier: "en_US_POSIX")
        return nf.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func formatRoundedAmount(_ value: Double?) -> String {
        guard let value else { return "—" }
        return formatInt(Int(value.rounded()))
    }

    static func formatPrice(_ value: Double?) -> String {
        guard let value else { return "—" }
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.minimumFractionDigits = 2
        nf.maximumFractionDigits = 2
        nf.locale = Locale(identifier: "en_US_POSIX")
        return nf.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    static func formatPct(_ value: Double?) -> String {
        guard let value else { return "未列明" }
        return String(format: "%.4f%%", value * 100.0)
    }

    static func currencyRank(_ currency: String) -> (Int, String) {
        let c = currency.uppercased()
        if c == "HKD" { return (0, c) }
        if c == "RMB" { return (1, c) }
        return (2, c)
    }

    static func formatMktCapYi(_ yi: Double?, currency: String = "HKD") -> String {
        guard let yi, yi > 0 else { return "—" }
        let unit = currency.uppercased() == "CNY" ? "億人民幣" : "億港元"
        if yi >= 10000 {
            return String(format: "%.2f 萬%@", yi / 10000.0, unit)
        } else if yi >= 100 {
            return String(format: "%.1f %@", yi, unit)
        }
        return String(format: "%.2f %@", yi, unit)
    }
}
