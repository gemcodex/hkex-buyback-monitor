import Foundation

// MARK: - Defensive JSON Decoding Helpers

private extension KeyedDecodingContainer {
    func decodeLossyDouble(forKey key: Key) -> Double? {
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return v }
        if let i = try? decodeIfPresent(Int.self, forKey: key) { return Double(i) }
        if let s = try? decodeIfPresent(String.self, forKey: key) {
            return Double(s.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    func decodeLossyInt(forKey key: Key) -> Int? {
        if let v = try? decodeIfPresent(Int.self, forKey: key) { return v }
        if let d = try? decodeIfPresent(Double.self, forKey: key) { return Int(d.rounded()) }
        if let s = try? decodeIfPresent(String.self, forKey: key) {
            let cleaned = s.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            if let i = Int(cleaned) { return i }
            if let d = Double(cleaned) { return Int(d.rounded()) }
        }
        return nil
    }

    func decodeLossyString(forKey key: Key) -> String? {
        if let s = try? decodeIfPresent(String.self, forKey: key) { return s }
        if let i = try? decodeIfPresent(Int.self, forKey: key) { return String(i) }
        if let d = try? decodeIfPresent(Double.self, forKey: key) { return String(d) }
        return nil
    }

    func decodeLossyBool(forKey key: Key) -> Bool? {
        if let b = try? decodeIfPresent(Bool.self, forKey: key) { return b }
        if let i = try? decodeIfPresent(Int.self, forKey: key) { return i != 0 }
        return nil
    }
}

/// Arbitrary JSON value for defensive decoding of columnar shard rows.
enum JSONValue: Decodable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            self = .null
        } else if let b = try? c.decode(Bool.self) {
            self = .bool(b)
        } else if let d = try? c.decode(Double.self) {
            self = .number(d)
        } else if let s = try? c.decode(String.self) {
            self = .string(s)
        } else {
            self = .null
        }
    }

    var stringValue: String? {
        switch self {
        case .string(let s): return s
        case .number(let d):
            if d.rounded() == d && abs(d) < 1e15 { return String(Int64(d)) }
            return String(d)
        case .bool(let b): return b ? "true" : "false"
        case .null: return nil
        }
    }

    var doubleValue: Double? {
        switch self {
        case .number(let d): return d
        case .string(let s): return Double(s.replacingOccurrences(of: ",", with: ""))
        default: return nil
        }
    }

    var intValue: Int? {
        guard let d = doubleValue else { return nil }
        return Int(d.rounded())
    }
}

private struct AnyCodingKey: CodingKey {
    var stringValue: String
    var intValue: Int?
    init?(stringValue: String) { self.stringValue = stringValue; self.intValue = nil }
    init?(intValue: Int) { self.stringValue = String(intValue); self.intValue = intValue }
}

// MARK: - 1. history_index.json

struct HistoryShardMeta: Codable, Identifiable, Hashable {
    let year: Int
    let file: String
    let rows: Int
    let tradingDays: Int
    let firstDate: String
    let lastDate: String

    var id: Int { year }

    enum CodingKeys: String, CodingKey {
        case year, file, rows, count, records
        case tradingDays = "trading_days"
        case firstDate = "first_date"
        case lastDate = "last_date"
        case minDate = "min_date"
        case maxDate = "max_date"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        year = c.decodeLossyInt(forKey: .year) ?? 0
        file = c.decodeLossyString(forKey: .file) ?? "history_\(year).json"
        rows = c.decodeLossyInt(forKey: .records) ?? c.decodeLossyInt(forKey: .rows) ?? c.decodeLossyInt(forKey: .count) ?? 0
        tradingDays = c.decodeLossyInt(forKey: .tradingDays) ?? 0
        firstDate = c.decodeLossyString(forKey: .minDate) ?? c.decodeLossyString(forKey: .firstDate) ?? ""
        lastDate = c.decodeLossyString(forKey: .maxDate) ?? c.decodeLossyString(forKey: .lastDate) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(year, forKey: .year)
        try c.encode(file, forKey: .file)
        try c.encode(rows, forKey: .rows)
        try c.encode(tradingDays, forKey: .tradingDays)
        try c.encode(firstDate, forKey: .firstDate)
        try c.encode(lastDate, forKey: .lastDate)
    }
}

struct YearlyPulseItem: Codable, Identifiable, Hashable {
    let year: Int
    let amountHKD: Double
    let companies: Int
    let tradingDates: Int

    var id: Int { year }

    enum CodingKeys: String, CodingKey {
        case year, companies
        case amountHKD = "amount_hkd"
        case totalAmountHKD = "total_amount_hkd"
        case tradingDays = "trading_days"
        case tradingDates = "trading_dates"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        year = c.decodeLossyInt(forKey: .year) ?? 0
        amountHKD = c.decodeLossyDouble(forKey: .amountHKD) ?? c.decodeLossyDouble(forKey: .totalAmountHKD) ?? 0
        companies = c.decodeLossyInt(forKey: .companies) ?? 0
        tradingDates = c.decodeLossyInt(forKey: .tradingDays) ?? c.decodeLossyInt(forKey: .tradingDates) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(year, forKey: .year)
        try c.encode(amountHKD, forKey: .amountHKD)
        try c.encode(companies, forKey: .companies)
        try c.encode(tradingDates, forKey: .tradingDays)
    }
}

struct MonthlyPulseItem: Codable, Identifiable, Hashable {
    let month: String
    let amountHKD: Double
    let companies: Int

    var id: String { month }

    enum CodingKeys: String, CodingKey {
        case month, companies
        case amountHKD = "amount_hkd"
        case totalAmountHKD = "total_amount_hkd"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        month = c.decodeLossyString(forKey: .month) ?? ""
        amountHKD = c.decodeLossyDouble(forKey: .amountHKD) ?? c.decodeLossyDouble(forKey: .totalAmountHKD) ?? 0
        companies = c.decodeLossyInt(forKey: .companies) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(month, forKey: .month)
        try c.encode(amountHKD, forKey: .amountHKD)
        try c.encode(companies, forKey: .companies)
    }
}

struct TopBuyerItem: Codable, Identifiable, Hashable {
    let code: String
    let nameZh: String
    let amountHKD: Double
    let days: Int
    let cancelRatio: Double?

    var id: String { code }

    enum CodingKeys: String, CodingKey {
        case code, days
        case nameZh = "name_zh"
        case amountHKD = "amount_hkd"
        case cancelRatio = "cancel_ratio"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = c.decodeLossyString(forKey: .code) ?? ""
        nameZh = c.decodeLossyString(forKey: .nameZh) ?? code
        amountHKD = c.decodeLossyDouble(forKey: .amountHKD) ?? 0
        days = c.decodeLossyInt(forKey: .days) ?? 0
        cancelRatio = c.decodeLossyDouble(forKey: .cancelRatio)
    }
}

struct MarketPulseSummary: Codable {
    let yearlyTotals: [YearlyPulseItem]
    let monthlyTotals: [MonthlyPulseItem]
    let top2026: [TopBuyerItem]
    let topAll: [TopBuyerItem]

    enum CodingKeys: String, CodingKey {
        case yearlyTotals = "yearly_totals"
        case monthlyTotals = "monthly_totals"
        case top2026 = "top_2026"
        case topAll = "top_all"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        yearlyTotals = (try? c.decodeIfPresent([YearlyPulseItem].self, forKey: .yearlyTotals)) ?? []
        monthlyTotals = (try? c.decodeIfPresent([MonthlyPulseItem].self, forKey: .monthlyTotals)) ?? []
        top2026 = (try? c.decodeIfPresent([TopBuyerItem].self, forKey: .top2026)) ?? []
        topAll = (try? c.decodeIfPresent([TopBuyerItem].self, forKey: .topAll)) ?? []
    }
}

struct HistoryIndex: Codable {
    let updatedAtHKT: String
    let firstTradingDate: String
    let latestTradingDate: String
    let latestPublishDate: String?
    let totalRows: Int
    let totalCompanies: Int
    let fxToHKD: [String: Double]
    let shards: [HistoryShardMeta]
    let allTradingDates: [String]
    let marketPulse: MarketPulseSummary?

    enum CodingKeys: String, CodingKey {
        case updatedAtHKT = "updated_at_hkt"
        case firstTradingDate = "first_trading_date"
        case minTradingDate = "min_trading_date"
        case latestTradingDate = "latest_trading_date"
        case maxTradingDate = "max_trading_date"
        case latestPublishDate = "latest_publish_date"
        case totalRows = "total_rows"
        case totalRecords = "total_records"
        case totalCompanies = "total_companies"
        case fxToHKD = "fx_to_hkd"
        case shards
        case allTradingDates = "all_trading_dates"
        case tradingDates = "trading_dates"
        case years
        case marketPulse = "market_pulse"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        updatedAtHKT = c.decodeLossyString(forKey: .updatedAtHKT) ?? ""
        firstTradingDate = c.decodeLossyString(forKey: .minTradingDate)
            ?? c.decodeLossyString(forKey: .firstTradingDate)
            ?? "2024-01-02"
        latestTradingDate = c.decodeLossyString(forKey: .maxTradingDate)
            ?? c.decodeLossyString(forKey: .latestTradingDate)
            ?? ""
        latestPublishDate = c.decodeLossyString(forKey: .latestPublishDate)
        totalRows = c.decodeLossyInt(forKey: .totalRecords) ?? c.decodeLossyInt(forKey: .totalRows) ?? 0
        totalCompanies = c.decodeLossyInt(forKey: .totalCompanies) ?? 0
        fxToHKD = (try? c.decodeIfPresent([String: Double].self, forKey: .fxToHKD)) ?? [
            "HKD": 1.0, "RMB": 1.1727, "CNY": 1.1727, "USD": 7.8382, "GBP": 10.0242, "EUR": 8.3853, "MYR": 1.76
        ]
        if let s = try? c.decodeIfPresent([HistoryShardMeta].self, forKey: .shards) {
            shards = s
        } else if let years = try? c.decodeIfPresent([Int].self, forKey: .years) {
            shards = years.compactMap { yr in
                try? JSONDecoder().decode(
                    HistoryShardMeta.self,
                    from: JSONSerialization.data(withJSONObject: ["year": yr, "file": "history_\(yr).json"])
                )
            }
        } else {
            shards = []
        }
        allTradingDates = (try? c.decodeIfPresent([String].self, forKey: .allTradingDates))
            ?? (try? c.decodeIfPresent([String].self, forKey: .tradingDates))
            ?? []
        marketPulse = try? c.decodeIfPresent(MarketPulseSummary.self, forKey: .marketPulse)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(updatedAtHKT, forKey: .updatedAtHKT)
        try c.encode(firstTradingDate, forKey: .firstTradingDate)
        try c.encode(latestTradingDate, forKey: .latestTradingDate)
        try c.encodeIfPresent(latestPublishDate, forKey: .latestPublishDate)
        try c.encode(totalRows, forKey: .totalRows)
        try c.encode(totalCompanies, forKey: .totalCompanies)
        try c.encode(fxToHKD, forKey: .fxToHKD)
        try c.encode(shards, forKey: .shards)
        try c.encode(allTradingDates, forKey: .allTradingDates)
        try c.encodeIfPresent(marketPulse, forKey: .marketPulse)
    }
}

// MARK: - 2. history_{year}.json Columnar Decoder

struct HistoryBuybackRow: Identifiable, Hashable {
    let id: String
    let tradingDate: String
    let publishDate: String
    let code: String
    let nameZh: String
    let companyEn: String
    let shares: Int
    let highPrice: Double?
    let lowPrice: Double?
    let amount: Double
    let amountHKD: Double
    let currency: String
    let method: String
    let cancelShares: Int?
    let treasuryShares: Int?
    let cumShares: Int?
    let cumPct: Double?
    let secType: String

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

    var vwap: Double? {
        guard shares > 0, amount > 0 else { return nil }
        return amount / Double(shares)
    }

    var vwapHKD: Double? {
        guard shares > 0, amountHKD > 0 else { return nil }
        return amountHKD / Double(shares)
    }
}

struct HistoryShardPayload: Decodable {
    let year: Int
    let currencies: [String]
    let methods: [String]
    let secTypes: [String]
    let companies: [String: [String]]
    let columns: [String]
    let rows: [[JSONValue]]

    enum CodingKeys: String, CodingKey {
        case year, currencies, methods, companies, columns, rows
        case secTypes = "sec_types"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        year = c.decodeLossyInt(forKey: .year) ?? 0
        currencies = (try? c.decodeIfPresent([String].self, forKey: .currencies)) ?? ["HKD"]
        methods = (try? c.decodeIfPresent([String].self, forKey: .methods)) ?? [""]
        secTypes = (try? c.decodeIfPresent([String].self, forKey: .secTypes)) ?? [""]
        companies = (try? c.decodeIfPresent([String: [String]].self, forKey: .companies)) ?? [:]
        columns = (try? c.decodeIfPresent([String].self, forKey: .columns)) ?? [
            "trading_date", "publish_date", "code", "shares", "high", "low",
            "amount", "curr_idx", "method_idx", "cancel", "treasury",
            "cum_shares", "cum_pct", "sec_idx"
        ]
        rows = (try? c.decodeIfPresent([[JSONValue]].self, forKey: .rows)) ?? []
    }

    func decodeRows(fxToHKD: [String: Double]) -> [HistoryBuybackRow] {
        var colMap: [String: Int] = [:]
        for (idx, name) in columns.enumerated() { colMap[name] = idx }

        func val(_ row: [JSONValue], _ key: String) -> JSONValue? {
            guard let i = colMap[key], i < row.count else { return nil }
            return row[i]
        }

        var result: [HistoryBuybackRow] = []
        result.reserveCapacity(rows.count)

        for (rIdx, row) in rows.enumerated() {
            let td = val(row, "trading_date")?.stringValue ?? ""
            guard td >= "2024-01-01" else { continue }
            let pd = val(row, "publish_date")?.stringValue ?? td
            let rawCode = val(row, "code")?.stringValue ?? ""
            guard !rawCode.isEmpty else { continue }
            let code = rawCode.count < 5 ? String(repeating: "0", count: 5 - rawCode.count) + rawCode : rawCode

            let names = companies[code] ?? []
            let nameZh = names.first.flatMap { $0.isEmpty ? nil : $0 } ?? code
            let compEn = names.count > 1 ? names[1] : ""

            let shares = val(row, "shares")?.intValue ?? 0
            let high = val(row, "high")?.doubleValue
            let low = val(row, "low")?.doubleValue ?? high
            let amt = val(row, "amount")?.doubleValue ?? 0
            let effAmt: Double = (amt <= 0 && shares > 0 && (high ?? 0) > 0) ? Double(shares) * (((high ?? 0) + (low ?? high ?? 0)) / 2.0) : amt

            let currIdx = val(row, "curr_idx")?.intValue ?? 0
            let curr = (0..<currencies.count).contains(currIdx) ? currencies[currIdx] : "HKD"
            let fx = fxToHKD[curr.uppercased()] ?? (curr.uppercased() == "RMB" || curr.uppercased() == "CNY" ? 1.1727 : 1.0)
            let amtHKD = effAmt * fx

            let methIdx = val(row, "method_idx")?.intValue ?? 0
            let method = (0..<methods.count).contains(methIdx) ? methods[methIdx] : ""
            let secIdx = val(row, "sec_idx")?.intValue ?? 0
            let secType = (0..<secTypes.count).contains(secIdx) ? secTypes[secIdx] : ""

            let cancel = val(row, "cancel")?.intValue
            let treasury = val(row, "treasury")?.intValue
            let cumShares = val(row, "cum_shares")?.intValue
            let cumPct = val(row, "cum_pct")?.doubleValue

            let id = "\(td)_\(code)_\(rIdx)"
            result.append(HistoryBuybackRow(
                id: id,
                tradingDate: td,
                publishDate: pd,
                code: code,
                nameZh: nameZh,
                companyEn: compEn,
                shares: shares,
                highPrice: high,
                lowPrice: low,
                amount: effAmt,
                amountHKD: amtHKD,
                currency: curr,
                method: method,
                cancelShares: cancel,
                treasuryShares: treasury,
                cumShares: cumShares,
                cumPct: cumPct,
                secType: secType
            ))
        }
        return result
    }
}

// MARK: - 3. companies_summary.json

struct CompanySummary: Identifiable, Hashable, Decodable {
    let code: String
    let nameZh: String
    let companyEn: String
    let firstDate: String
    let lastDate: String
    let daysAll: Int
    let days2024: Int
    let days2025: Int
    let days2026: Int
    let days60d: Int
    let days20d: Int
    let days5d: Int
    let amountAllHKD: Double
    let amount2024HKD: Double
    let amount2025HKD: Double
    let amount2026HKD: Double
    let amountTTMHKD: Double
    let amount60dHKD: Double
    let amount20dHKD: Double
    let amount5dHKD: Double
    let sharesAll: Int
    let sharesCancel: Int
    let sharesTreasury: Int
    let cancelRatio: Double?
    let vwapAllHKD: Double?
    let vwap2026HKD: Double?
    let vwap2025HKD: Double?
    let vwap2024HKD: Double?
    let vwap60dHKD: Double?
    let marketScope: String
    let hkDaysAll: Int
    let hkDays2024: Int
    let hkDays2025: Int
    let hkDays2026: Int
    let hkDays60d: Int
    let hkDays20d: Int
    let hkDays5d: Int
    let hkVwapAllHKD: Double?
    let hkVwap2026HKD: Double?
    let hkVwap2025HKD: Double?
    let hkVwap2024HKD: Double?
    let hkVwap60dHKD: Double?
    let aVwapRMB: Double?
    let hasPriceBreak: Bool
    let hkexStockId: Int?
    let isActiveHkex: Bool
    let highAll: Double?
    let lowAll: Double?
    let lastPriceHigh: Double?
    let lastPriceLow: Double?
    let lastAmountHKD: Double
    let lastCurr: String
    let latestCumPct: Double?
    let activeStreak: Int
    let daysSinceLast: Int

    var id: String { code }

    enum CodingKeys: String, CodingKey {
        case code
        case nameZh = "name_zh"
        case companyEn = "company_en"
        case firstDate = "first_date"
        case lastDate = "last_date"
        case daysAll = "days_all"
        case days2024 = "days_2024"
        case days2025 = "days_2025"
        case days2026 = "days_2026"
        case days60d = "days_60d"
        case days20d = "days_20d"
        case days5d = "days_5d"
        case amountAllHKD = "amount_all_hkd"
        case amount2024HKD = "amount_2024_hkd"
        case amount2025HKD = "amount_2025_hkd"
        case amount2026HKD = "amount_2026_hkd"
        case amountTTMHKD = "amount_ttm_hkd"
        case amount60dHKD = "amount_60d_hkd"
        case amount20dHKD = "amount_20d_hkd"
        case amount5dHKD = "amount_5d_hkd"
        case sharesAll = "shares_all"
        case sharesCancel = "shares_cancel"
        case sharesTreasury = "shares_treasury"
        case cancelRatio = "cancel_ratio"
        case vwapAllHKD = "vwap_all_hkd"
        case vwap2026HKD = "vwap_2026_hkd"
        case vwap2025HKD = "vwap_2025_hkd"
        case vwap2024HKD = "vwap_2024_hkd"
        case vwap60dHKD = "vwap_60d_hkd"
        case marketScope = "market_scope"
        case hkDaysAll = "hk_days_all"
        case hkDays2024 = "hk_days_2024"
        case hkDays2025 = "hk_days_2025"
        case hkDays2026 = "hk_days_2026"
        case hkDays60d = "hk_days_60d"
        case hkDays20d = "hk_days_20d"
        case hkDays5d = "hk_days_5d"
        case hkVwapAllHKD = "hk_vwap_all_hkd"
        case hkVwap2026HKD = "hk_vwap_2026_hkd"
        case hkVwap2025HKD = "hk_vwap_2025_hkd"
        case hkVwap2024HKD = "hk_vwap_2024_hkd"
        case hkVwap60dHKD = "hk_vwap_60d_hkd"
        case aVwapRMB = "a_vwap_rmb"
        case hasPriceBreak = "has_price_break"
        case hkexStockId = "hkex_stock_id"
        case isActiveHkex = "is_active_hkex"
        case highAll = "high_all"
        case lowAll = "low_all"
        case lastPriceHigh = "last_price_high"
        case lastPriceLow = "last_price_low"
        case lastAmountHKD = "last_amount_hkd"
        case lastCurr = "last_curr"
        case latestCumPct = "latest_cum_pct"
        case activeStreak = "active_streak"
        case daysSinceLast = "days_since_last"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawCode = c.decodeLossyString(forKey: .code) ?? ""
        code = rawCode.count < 5 && !rawCode.isEmpty
            ? String(repeating: "0", count: 5 - rawCode.count) + rawCode
            : rawCode
        nameZh = c.decodeLossyString(forKey: .nameZh) ?? code
        companyEn = c.decodeLossyString(forKey: .companyEn) ?? ""
        firstDate = c.decodeLossyString(forKey: .firstDate) ?? ""
        lastDate = c.decodeLossyString(forKey: .lastDate) ?? ""
        daysAll = c.decodeLossyInt(forKey: .daysAll) ?? 0
        days2024 = c.decodeLossyInt(forKey: .days2024) ?? 0
        days2025 = c.decodeLossyInt(forKey: .days2025) ?? 0
        days2026 = c.decodeLossyInt(forKey: .days2026) ?? 0
        days60d = c.decodeLossyInt(forKey: .days60d) ?? 0
        days20d = c.decodeLossyInt(forKey: .days20d) ?? 0
        days5d = c.decodeLossyInt(forKey: .days5d) ?? 0
        amountAllHKD = c.decodeLossyDouble(forKey: .amountAllHKD) ?? 0
        amount2024HKD = c.decodeLossyDouble(forKey: .amount2024HKD) ?? 0
        amount2025HKD = c.decodeLossyDouble(forKey: .amount2025HKD) ?? 0
        amount2026HKD = c.decodeLossyDouble(forKey: .amount2026HKD) ?? 0
        amountTTMHKD = c.decodeLossyDouble(forKey: .amountTTMHKD) ?? 0
        amount60dHKD = c.decodeLossyDouble(forKey: .amount60dHKD) ?? 0
        amount20dHKD = c.decodeLossyDouble(forKey: .amount20dHKD) ?? 0
        amount5dHKD = c.decodeLossyDouble(forKey: .amount5dHKD) ?? 0
        sharesAll = c.decodeLossyInt(forKey: .sharesAll) ?? 0
        sharesCancel = c.decodeLossyInt(forKey: .sharesCancel) ?? 0
        sharesTreasury = c.decodeLossyInt(forKey: .sharesTreasury) ?? 0
        cancelRatio = c.decodeLossyDouble(forKey: .cancelRatio)
        vwapAllHKD = c.decodeLossyDouble(forKey: .vwapAllHKD)
        vwap2026HKD = c.decodeLossyDouble(forKey: .vwap2026HKD)
        vwap2025HKD = c.decodeLossyDouble(forKey: .vwap2025HKD)
        vwap2024HKD = c.decodeLossyDouble(forKey: .vwap2024HKD)
        vwap60dHKD = c.decodeLossyDouble(forKey: .vwap60dHKD)
        let decodedScope = c.decodeLossyString(forKey: .marketScope) ?? "HK_ONLY"
        marketScope = decodedScope
        hkDaysAll = c.decodeLossyInt(forKey: .hkDaysAll) ?? (decodedScope == "A_ONLY" ? 0 : daysAll)
        hkDays2024 = c.decodeLossyInt(forKey: .hkDays2024) ?? (decodedScope == "A_ONLY" ? 0 : days2024)
        hkDays2025 = c.decodeLossyInt(forKey: .hkDays2025) ?? (decodedScope == "A_ONLY" ? 0 : days2025)
        hkDays2026 = c.decodeLossyInt(forKey: .hkDays2026) ?? (decodedScope == "A_ONLY" ? 0 : days2026)
        hkDays60d = c.decodeLossyInt(forKey: .hkDays60d) ?? (decodedScope == "A_ONLY" ? 0 : days60d)
        hkDays20d = c.decodeLossyInt(forKey: .hkDays20d) ?? (decodedScope == "A_ONLY" ? 0 : days20d)
        hkDays5d = c.decodeLossyInt(forKey: .hkDays5d) ?? (decodedScope == "A_ONLY" ? 0 : days5d)
        hkVwapAllHKD = c.decodeLossyDouble(forKey: .hkVwapAllHKD)
        hkVwap2026HKD = c.decodeLossyDouble(forKey: .hkVwap2026HKD)
        hkVwap2025HKD = c.decodeLossyDouble(forKey: .hkVwap2025HKD)
        hkVwap2024HKD = c.decodeLossyDouble(forKey: .hkVwap2024HKD)
        hkVwap60dHKD = c.decodeLossyDouble(forKey: .hkVwap60dHKD)
        aVwapRMB = c.decodeLossyDouble(forKey: .aVwapRMB)
        hasPriceBreak = c.decodeLossyBool(forKey: .hasPriceBreak) ?? false
        hkexStockId = c.decodeLossyInt(forKey: .hkexStockId)
        isActiveHkex = c.decodeLossyBool(forKey: .isActiveHkex) ?? true
        highAll = c.decodeLossyDouble(forKey: .highAll)
        lowAll = c.decodeLossyDouble(forKey: .lowAll)
        lastPriceHigh = c.decodeLossyDouble(forKey: .lastPriceHigh)
        lastPriceLow = c.decodeLossyDouble(forKey: .lastPriceLow)
        lastAmountHKD = c.decodeLossyDouble(forKey: .lastAmountHKD) ?? 0
        lastCurr = c.decodeLossyString(forKey: .lastCurr) ?? "HKD"
        latestCumPct = c.decodeLossyDouble(forKey: .latestCumPct)
        activeStreak = c.decodeLossyInt(forKey: .activeStreak) ?? 0
        daysSinceLast = c.decodeLossyInt(forKey: .daysSinceLast) ?? 0
    }

    func amount(for window: ScreenerWindow) -> Double {
        switch window {
        case .last5d: return amount5dHKD
        case .last20d: return amount20dHKD
        case .last60d: return amount60dHKD
        case .y2026: return amount2026HKD
        case .y2025: return amount2025HKD
        case .y2024: return amount2024HKD
        case .all2024: return amountAllHKD
        }
    }

    func days(for window: ScreenerWindow) -> Int {
        switch window {
        case .last5d: return days5d
        case .last20d: return days20d
        case .last60d: return days60d
        case .y2026: return days2026
        case .y2025: return days2025
        case .y2024: return days2024
        case .all2024: return daysAll
        }
    }

    func hkDays(for window: ScreenerWindow) -> Int {
        switch window {
        case .last5d: return hkDays5d
        case .last20d: return hkDays20d
        case .last60d: return hkDays60d
        case .y2026: return hkDays2026
        case .y2025: return hkDays2025
        case .y2024: return hkDays2024
        case .all2024: return hkDaysAll
        }
    }

    func hkVwap(for window: ScreenerWindow) -> Double? {
        guard marketScope != "A_ONLY" else { return nil }
        switch window {
        case .last5d, .last20d, .last60d:
            return hkVwap60dHKD ?? hkVwapAllHKD
        case .y2026:
            return hkVwap2026HKD
        case .y2025:
            return hkVwap2025HKD
        case .y2024:
            return hkVwap2024HKD
        case .all2024:
            return hkVwapAllHKD
        }
    }

    var isMostlyCancelled: Bool {
        if let ratio = cancelRatio { return ratio >= 0.5 }
        return sharesCancel > 0 && sharesCancel >= sharesTreasury
    }
}

struct CompaniesSummaryResponse: Decodable {
    let asOfTradingDate: String
    let fxToHKD: [String: Double]
    let companies: [CompanySummary]

    enum CodingKeys: String, CodingKey {
        case asOfTradingDate = "as_of_trading_date"
        case fxToHKD = "fx_to_hkd"
        case companies
    }

    init(from decoder: Decoder) throws {
        if let container = try? decoder.container(keyedBy: CodingKeys.self),
           container.contains(.companies) {
            asOfTradingDate = container.decodeLossyString(forKey: .asOfTradingDate) ?? ""
            fxToHKD = (try? container.decodeIfPresent([String: Double].self, forKey: .fxToHKD)) ?? [:]
            companies = (try? container.decodeIfPresent([CompanySummary].self, forKey: .companies)) ?? []
        } else if let arr = try? decoder.singleValueContainer().decode([CompanySummary].self) {
            asOfTradingDate = ""
            fxToHKD = [:]
            companies = arr
        } else {
            let dyn = try decoder.container(keyedBy: AnyCodingKey.self)
            var list: [CompanySummary] = []
            for key in dyn.allKeys {
                if let item = try? dyn.decode(CompanySummary.self, forKey: key) {
                    list.append(item)
                }
            }
            asOfTradingDate = ""
            fxToHKD = [:]
            companies = list.sorted { $0.amountAllHKD > $1.amountAllHKD }
        }
    }
}

// MARK: - 4. daily_changes.json (5 Non-Overlapping Buckets)

enum SignalBucket: String, CaseIterable, Identifiable {
    case newlyInitiated = "newly_initiated"
    case resumed = "resumed"
    case continuing = "continuing"
    case stopped1d = "stopped_1d"
    case pausedRegular = "paused_regular"

    var id: String { rawValue }

    var titleZh: String {
        titleZh(isCustom: false)
    }

    func titleZh(isCustom: Bool) -> String {
        if isCustom {
            switch self {
            case .newlyInitiated: return "較基準日新進場"
            case .resumed: return "較基準日回歸回購"
            case .continuing: return "兩日均回購"
            case .stopped1d: return "較基準日退場"
            case .pausedRegular: return "常規買家近期暫停"
            }
        }
        switch self {
        case .newlyInitiated: return "新加入回購"
        case .resumed: return "休整後重啟"
        case .continuing: return "持續及加碼"
        case .stopped1d: return "較對比日停手"
        case .pausedRegular: return "正式暫停回購"
        }
    }

    var shortZh: String {
        switch self {
        case .newlyInitiated: return "新加入"
        case .resumed: return "重啟"
        case .continuing: return "持續"
        case .stopped1d: return "單日停手"
        case .pausedRegular: return "暫停"
        }
    }

    var systemImage: String {
        switch self {
        case .newlyInitiated: return "sparkles"
        case .resumed: return "arrow.clockwise.circle.fill"
        case .continuing: return "flame.fill"
        case .stopped1d: return "pause.circle"
        case .pausedRegular: return "stop.circle.fill"
        }
    }
}

struct SignalEntry: Identifiable, Hashable, Decodable {
    let code: String
    let nameZh: String
    let companyEn: String
    let amountHKD: Double
    let prevAmountHKD: Double?
    let amountChgPct: Double?
    let shares: Int
    let sharesChgPct: Double?
    let vwap: Double?
    let vwapHKD: Double?
    let curr: String
    let isAOnly: Bool
    let cumPct: Double?
    let streak: Int
    let gapDays: Int
    let lastDate: String?
    let prevDate: String?
    let isFirstSince2024: Bool
    let isNewMandate: Bool
    let isAccelerating: Bool
    let recent30dDays: Int?
    let reasonTag: String?

    var id: String { code }

    enum CodingKeys: String, CodingKey {
        case code, shares, vwap, curr, streak
        case vwapHKD = "vwap_hkd"
        case isAOnly = "is_a_only"
        case nameZh = "name_zh"
        case companyEn = "company_en"
        case amountHKD = "amount_hkd"
        case prevAmountHKD = "prev_amount_hkd"
        case lastAmountHKD = "last_amount_hkd"
        case amountChgPct = "amount_chg_pct"
        case prevShares = "prev_shares"
        case sharesChgPct = "shares_chg_pct"
        case prevHigh = "prev_high"
        case lastHigh = "last_high"
        case cumPct = "cum_pct"
        case latestCumPct = "latest_cum_pct"
        case streakBefore = "streak_before"
        case gapDays = "gap_days"
        case daysPaused = "days_paused"
        case lastDate = "last_date"
        case lastPrevDate = "last_prev_date"
        case prevDate = "prev_date"
        case isFirstSince2024 = "is_first_since_2024"
        case isNewMandate = "is_new_mandate"
        case isAccelerating = "is_accelerating"
        case recent30dDays = "recent_30d_days"
        case reasonTag = "reason_tag"
    }

    init(
        code: String,
        nameZh: String,
        companyEn: String = "",
        amountHKD: Double = 0,
        prevAmountHKD: Double? = nil,
        amountChgPct: Double? = nil,
        shares: Int = 0,
        sharesChgPct: Double? = nil,
        vwap: Double? = nil,
        vwapHKD: Double? = nil,
        curr: String = "HKD",
        isAOnly: Bool = false,
        cumPct: Double? = nil,
        streak: Int = 0,
        gapDays: Int = 0,
        lastDate: String? = nil,
        prevDate: String? = nil,
        isFirstSince2024: Bool = false,
        isNewMandate: Bool = false,
        isAccelerating: Bool = false,
        recent30dDays: Int? = nil,
        reasonTag: String? = nil
    ) {
        self.code = code
        self.nameZh = nameZh
        self.companyEn = companyEn
        self.amountHKD = amountHKD
        self.prevAmountHKD = prevAmountHKD
        self.amountChgPct = amountChgPct
        self.shares = shares
        self.sharesChgPct = sharesChgPct
        self.vwap = vwap
        self.vwapHKD = vwapHKD
        self.curr = curr
        self.isAOnly = isAOnly
        self.cumPct = cumPct
        self.streak = streak
        self.gapDays = gapDays
        self.lastDate = lastDate
        self.prevDate = prevDate
        self.isFirstSince2024 = isFirstSince2024
        self.isNewMandate = isNewMandate
        self.isAccelerating = isAccelerating
        self.recent30dDays = recent30dDays
        self.reasonTag = reasonTag
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawCode = c.decodeLossyString(forKey: .code) ?? ""
        code = rawCode.count < 5 && !rawCode.isEmpty
            ? String(repeating: "0", count: 5 - rawCode.count) + rawCode
            : rawCode
        nameZh = c.decodeLossyString(forKey: .nameZh) ?? code
        companyEn = c.decodeLossyString(forKey: .companyEn) ?? ""
        amountHKD = c.decodeLossyDouble(forKey: .amountHKD)
            ?? c.decodeLossyDouble(forKey: .lastAmountHKD)
            ?? 0
        prevAmountHKD = c.decodeLossyDouble(forKey: .prevAmountHKD)
            ?? c.decodeLossyDouble(forKey: .lastAmountHKD)
        amountChgPct = c.decodeLossyDouble(forKey: .amountChgPct)
        shares = c.decodeLossyInt(forKey: .shares) ?? c.decodeLossyInt(forKey: .prevShares) ?? 0
        sharesChgPct = c.decodeLossyDouble(forKey: .sharesChgPct)
        vwap = c.decodeLossyDouble(forKey: .vwap)
            ?? c.decodeLossyDouble(forKey: .prevHigh)
            ?? c.decodeLossyDouble(forKey: .lastHigh)
        vwapHKD = c.decodeLossyDouble(forKey: .vwapHKD)
        curr = c.decodeLossyString(forKey: .curr) ?? "HKD"
        isAOnly = c.decodeLossyBool(forKey: .isAOnly) ?? false
        cumPct = c.decodeLossyDouble(forKey: .cumPct) ?? c.decodeLossyDouble(forKey: .latestCumPct)
        streak = c.decodeLossyInt(forKey: .streak) ?? c.decodeLossyInt(forKey: .streakBefore) ?? 0
        gapDays = c.decodeLossyInt(forKey: .gapDays) ?? c.decodeLossyInt(forKey: .daysPaused) ?? 0
        lastDate = c.decodeLossyString(forKey: .lastDate) ?? c.decodeLossyString(forKey: .lastPrevDate)
        prevDate = c.decodeLossyString(forKey: .prevDate) ?? c.decodeLossyString(forKey: .lastPrevDate)
        isFirstSince2024 = c.decodeLossyBool(forKey: .isFirstSince2024) ?? false
        isNewMandate = c.decodeLossyBool(forKey: .isNewMandate) ?? false
        isAccelerating = c.decodeLossyBool(forKey: .isAccelerating) ?? ((amountChgPct ?? 0) >= 20.0)
        recent30dDays = c.decodeLossyInt(forKey: .recent30dDays)
        reasonTag = c.decodeLossyString(forKey: .reasonTag)
    }
}

struct DayChangesSnapshot: Identifiable, Decodable {
    let targetDate: String
    let compareDate: String
    let newlyInitiated: [SignalEntry]
    let resumed: [SignalEntry]
    let continuing: [SignalEntry]
    let stopped1d: [SignalEntry]
    let pausedRegular: [SignalEntry]
    let isCustomComparison: Bool

    var id: String { "\(targetDate)_vs_\(compareDate)" }

    enum CodingKeys: String, CodingKey {
        case targetDate = "target_date"
        case tradingDate = "trading_date"
        case compareDate = "compare_date"
        case prevTradingDate = "prev_trading_date"
        case prevDate = "prev_date"
        case date
        case newlyInitiated = "newly_initiated"
        case resumed, continuing
        case stopped1d = "stopped_1d"
        case pausedRegular = "paused_regular"
        case isCustomComparison = "is_custom_comparison"
    }

    init(
        targetDate: String,
        compareDate: String,
        newlyInitiated: [SignalEntry],
        resumed: [SignalEntry],
        continuing: [SignalEntry],
        stopped1d: [SignalEntry],
        pausedRegular: [SignalEntry],
        isCustomComparison: Bool = false
    ) {
        self.targetDate = targetDate
        self.compareDate = compareDate
        self.newlyInitiated = newlyInitiated
        self.resumed = resumed
        self.continuing = continuing
        self.stopped1d = stopped1d
        self.pausedRegular = pausedRegular
        self.isCustomComparison = isCustomComparison
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        targetDate = c.decodeLossyString(forKey: .tradingDate)
            ?? c.decodeLossyString(forKey: .targetDate)
            ?? c.decodeLossyString(forKey: .date)
            ?? ""
        compareDate = c.decodeLossyString(forKey: .prevTradingDate)
            ?? c.decodeLossyString(forKey: .compareDate)
            ?? c.decodeLossyString(forKey: .prevDate)
            ?? ""
        newlyInitiated = (try? c.decodeIfPresent([SignalEntry].self, forKey: .newlyInitiated)) ?? []
        resumed = (try? c.decodeIfPresent([SignalEntry].self, forKey: .resumed)) ?? []
        continuing = (try? c.decodeIfPresent([SignalEntry].self, forKey: .continuing)) ?? []
        stopped1d = (try? c.decodeIfPresent([SignalEntry].self, forKey: .stopped1d)) ?? []
        pausedRegular = (try? c.decodeIfPresent([SignalEntry].self, forKey: .pausedRegular)) ?? []
        isCustomComparison = c.decodeLossyBool(forKey: .isCustomComparison) ?? false
    }

    func items(for bucket: SignalBucket) -> [SignalEntry] {
        switch bucket {
        case .newlyInitiated: return newlyInitiated
        case .resumed: return resumed
        case .continuing: return continuing
        case .stopped1d: return stopped1d
        case .pausedRegular: return pausedRegular
        }
    }

    func count(for bucket: SignalBucket) -> Int {
        items(for: bucket).count
    }
}

struct DailyChangesResponse: Decodable {
    let latestDate: String
    let snapshotsByDate: [String: DayChangesSnapshot]

    enum CodingKeys: String, CodingKey {
        case latestDate = "latest_date"
        case asOfTradingDate = "as_of_trading_date"
        case dates
        case byDate = "by_date"
        case snapshots
    }

    init(from decoder: Decoder) throws {
        if let c = try? decoder.container(keyedBy: CodingKeys.self) {
            latestDate = c.decodeLossyString(forKey: .asOfTradingDate)
                ?? c.decodeLossyString(forKey: .latestDate)
                ?? ""
            if let dict = try? c.decodeIfPresent([String: DayChangesSnapshot].self, forKey: .byDate) {
                snapshotsByDate = dict
            } else if let dict = try? c.decodeIfPresent([String: DayChangesSnapshot].self, forKey: .snapshots) {
                snapshotsByDate = dict
            } else if let dict = try? c.decodeIfPresent([String: DayChangesSnapshot].self, forKey: .dates) {
                snapshotsByDate = dict
            } else {
                snapshotsByDate = [:]
            }
        } else {
            let dyn = try decoder.container(keyedBy: AnyCodingKey.self)
            var map: [String: DayChangesSnapshot] = [:]
            for key in dyn.allKeys {
                if let snap = try? dyn.decode(DayChangesSnapshot.self, forKey: key) {
                    map[key.stringValue] = snap
                }
            }
            snapshotsByDate = map
            latestDate = map.keys.sorted().last ?? ""
        }
    }
}

// MARK: - 5. financials_5y.json (Defensive Multi-Layout Decoder)

struct IncomeStatementRow: Identifiable, Hashable, Decodable {
    let period: String
    let rev: Double?       // 百萬元
    let gp: Double?
    let op: Double?
    let finCost: Double?
    let pbt: Double?
    let tax: Double?
    let miPnl: Double?
    let np: Double?
    let eps: Double?

    var id: String { period }

    enum CodingKeys: String, CodingKey {
        case period, year, rev, gp, op, pbt, tax, np, eps
        case finCost = "fin_cost"
        case miPnl = "mi_pnl"
    }

    init(period: String, rev: Double?, gp: Double?, op: Double?, finCost: Double?, pbt: Double?, tax: Double?, miPnl: Double?, np: Double?, eps: Double?) {
        self.period = period; self.rev = rev; self.gp = gp; self.op = op
        self.finCost = finCost; self.pbt = pbt; self.tax = tax; self.miPnl = miPnl
        self.np = np; self.eps = eps
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        period = c.decodeLossyString(forKey: .period) ?? c.decodeLossyString(forKey: .year) ?? ""
        rev = c.decodeLossyDouble(forKey: .rev)
        gp = c.decodeLossyDouble(forKey: .gp)
        op = c.decodeLossyDouble(forKey: .op)
        finCost = c.decodeLossyDouble(forKey: .finCost)
        pbt = c.decodeLossyDouble(forKey: .pbt)
        tax = c.decodeLossyDouble(forKey: .tax)
        miPnl = c.decodeLossyDouble(forKey: .miPnl)
        np = c.decodeLossyDouble(forKey: .np)
        eps = c.decodeLossyDouble(forKey: .eps)
    }
}

struct BalanceSheetRow: Identifiable, Hashable, Decodable {
    let period: String
    let cash: Double?
    let restrictedCash: Double?
    let liquidInv: Double?
    let stDebt: Double?
    let ltDebt: Double?
    let notesDebt: Double?
    let leaseDebt: Double?
    let totalAssets: Double?
    let totalLiab: Double?
    let mi: Double?
    let equity: Double?
    let totalEquity: Double?
    let strictNetCash: Double?

    var id: String { period }

    enum CodingKeys: String, CodingKey {
        case period, year, cash, mi, equity
        case restrictedCash = "restricted_cash"
        case liquidInv = "liquid_inv"
        case stDebt = "st_debt"
        case ltDebt = "lt_debt"
        case notesDebt = "notes_debt"
        case leaseDebt = "lease_debt"
        case totalAssets = "total_assets"
        case totalLiab = "total_liab"
        case totalEquity = "total_equity"
        case strictNetCash = "strict_net_cash"
    }

    init(period: String, cash: Double?, restrictedCash: Double?, liquidInv: Double?, stDebt: Double?, ltDebt: Double?, notesDebt: Double?, leaseDebt: Double?, totalAssets: Double?, totalLiab: Double?, mi: Double?, equity: Double?, totalEquity: Double?, strictNetCash: Double?) {
        self.period = period; self.cash = cash; self.restrictedCash = restrictedCash
        self.liquidInv = liquidInv; self.stDebt = stDebt; self.ltDebt = ltDebt
        self.notesDebt = notesDebt; self.leaseDebt = leaseDebt; self.totalAssets = totalAssets
        self.totalLiab = totalLiab; self.mi = mi; self.equity = equity
        self.totalEquity = totalEquity; self.strictNetCash = strictNetCash
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        period = c.decodeLossyString(forKey: .period) ?? c.decodeLossyString(forKey: .year) ?? ""
        cash = c.decodeLossyDouble(forKey: .cash)
        restrictedCash = c.decodeLossyDouble(forKey: .restrictedCash)
        liquidInv = c.decodeLossyDouble(forKey: .liquidInv)
        stDebt = c.decodeLossyDouble(forKey: .stDebt)
        ltDebt = c.decodeLossyDouble(forKey: .ltDebt)
        notesDebt = c.decodeLossyDouble(forKey: .notesDebt)
        leaseDebt = c.decodeLossyDouble(forKey: .leaseDebt)
        totalAssets = c.decodeLossyDouble(forKey: .totalAssets)
        totalLiab = c.decodeLossyDouble(forKey: .totalLiab)
        mi = c.decodeLossyDouble(forKey: .mi)
        equity = c.decodeLossyDouble(forKey: .equity)
        totalEquity = c.decodeLossyDouble(forKey: .totalEquity)
        strictNetCash = c.decodeLossyDouble(forKey: .strictNetCash)
    }
}

struct CashFlowRow: Identifiable, Hashable, Decodable {
    let period: String
    let cfo: Double?
    let capex: Double?
    let cfi: Double?
    let cff: Double?
    let divPaid: Double?
    let strictFCF: Double?

    var id: String { period }

    enum CodingKeys: String, CodingKey {
        case period, year, cfo, capex, cfi, cff
        case divPaid = "div_paid"
        case strictFCF = "strict_fcf"
    }

    init(period: String, cfo: Double?, capex: Double?, cfi: Double?, cff: Double?, divPaid: Double?, strictFCF: Double?) {
        self.period = period; self.cfo = cfo; self.capex = capex
        self.cfi = cfi; self.cff = cff; self.divPaid = divPaid; self.strictFCF = strictFCF
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        period = c.decodeLossyString(forKey: .period) ?? c.decodeLossyString(forKey: .year) ?? ""
        cfo = c.decodeLossyDouble(forKey: .cfo)
        capex = c.decodeLossyDouble(forKey: .capex)
        cfi = c.decodeLossyDouble(forKey: .cfi)
        cff = c.decodeLossyDouble(forKey: .cff)
        divPaid = c.decodeLossyDouble(forKey: .divPaid)
        strictFCF = c.decodeLossyDouble(forKey: .strictFCF)
    }
}

struct ValuationSnapshot: Hashable, Decodable {
    let priceHKD: Double?
    let changePct: Double?
    let secTypeZh: String
    let divTaxRate: Double
    let ahMcapHKD: Double?
    let hkMcapHKD: Double?
    let evHKD: Double?
    let peTTM: Double?
    let pb: Double?
    let evEBIT: Double?
    let fcfYieldPct: Double?
    let netCashMcapPct: Double?
    let divYieldPretax: Double?
    let divYieldAftertax: Double?
    let buybackYieldTTM: Double?
    let totalYieldAftertax: Double?
    let isSpecialDivSuspect: Bool
    let isExtremeFcfOutlier: Bool
    let issuedShares: Double?
    let strictNetCashHKD: Double?
    let strictFCFHKD: Double?
    let anchorMetric: String?
    let anchorValHKD: Double?
    let bearMultiple: Double
    let baseMultiple: Double
    let bullMultiple: Double
    let bearTargetHKD: Double?
    let baseTargetHKD: Double?
    let bullTargetHKD: Double?

    enum CodingKeys: String, CodingKey {
        case pb
        case priceHKD = "price_hkd"
        case price
        case changePct = "change_pct"
        case secTypeZh = "sec_type_zh"
        case divTaxRate = "div_tax_rate"
        case ahMcapHKD = "ah_mcap_hkd"
        case hkMcapHKD = "hk_mcap_hkd"
        case evHKD = "ev_hkd"
        case peTTM = "pe_ttm"
        case evEBIT = "ev_ebit"
        case fcfYieldPct = "fcf_yield_pct"
        case netCashMcapPct = "net_cash_mcap_pct"
        case divYieldPretax = "div_yield_pretax"
        case divYieldAftertax = "div_yield_aftertax"
        case buybackYieldTTM = "buyback_yield_ttm"
        case totalYieldAftertax = "total_yield_aftertax"
        case isSpecialDivSuspect = "is_special_div_suspect"
        case isExtremeFcfOutlier = "is_extreme_fcf_outlier"
        case issuedShares = "issued_shares"
        case strictNetCashHKD = "strict_net_cash_hkd"
        case strictFCFHKD = "strict_fcf_hkd"
        case anchorMetric = "anchor_metric"
        case anchorValHKD = "anchor_val_hkd"
        case bearMultiple = "bear_multiple"
        case baseMultiple = "base_multiple"
        case bullMultiple = "bull_multiple"
        case bearTargetHKD = "bear_target_hkd"
        case baseTargetHKD = "base_target_hkd"
        case bullTargetHKD = "bull_target_hkd"
        case scenarios
    }

    private struct ScenarioPayload: Decodable {
        let anchorMetric: String?
        let anchorValHKD: Double?
        let issuedShares: Double?
        let netCashHKD: Double?
        let bear: Double?
        let base: Double?
        let bull: Double?
        let bearMult: Double?
        let baseMult: Double?
        let bullMult: Double?

        enum CodingKeys: String, CodingKey {
            case bear, base, bull
            case anchorMetric = "anchor_metric"
            case anchorValHKD = "anchor_val_hkd"
            case issuedShares = "issued_shares"
            case netCashHKD = "net_cash_hkd"
            case bearMult = "bear_mult"
            case baseMult = "base_mult"
            case bullMult = "bull_mult"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            anchorMetric = c.decodeLossyString(forKey: .anchorMetric)
            anchorValHKD = c.decodeLossyDouble(forKey: .anchorValHKD)
            issuedShares = c.decodeLossyDouble(forKey: .issuedShares)
            netCashHKD = c.decodeLossyDouble(forKey: .netCashHKD)
            bear = c.decodeLossyDouble(forKey: .bear)
            base = c.decodeLossyDouble(forKey: .base)
            bull = c.decodeLossyDouble(forKey: .bull)
            bearMult = c.decodeLossyDouble(forKey: .bearMult)
            baseMult = c.decodeLossyDouble(forKey: .baseMult)
            bullMult = c.decodeLossyDouble(forKey: .bullMult)
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let sc = try? c.decodeIfPresent(ScenarioPayload.self, forKey: .scenarios)

        priceHKD = c.decodeLossyDouble(forKey: .priceHKD) ?? c.decodeLossyDouble(forKey: .price)
        changePct = c.decodeLossyDouble(forKey: .changePct)
        secTypeZh = c.decodeLossyString(forKey: .secTypeZh) ?? "非H股"
        divTaxRate = c.decodeLossyDouble(forKey: .divTaxRate) ?? (secTypeZh == "H股" || secTypeZh == "紅籌股" ? 0.10 : 0.0)
        ahMcapHKD = c.decodeLossyDouble(forKey: .ahMcapHKD)
        hkMcapHKD = c.decodeLossyDouble(forKey: .hkMcapHKD)
        evHKD = c.decodeLossyDouble(forKey: .evHKD)
        peTTM = c.decodeLossyDouble(forKey: .peTTM)
        pb = c.decodeLossyDouble(forKey: .pb)
        evEBIT = c.decodeLossyDouble(forKey: .evEBIT)
        fcfYieldPct = c.decodeLossyDouble(forKey: .fcfYieldPct)
        netCashMcapPct = c.decodeLossyDouble(forKey: .netCashMcapPct)
        divYieldPretax = c.decodeLossyDouble(forKey: .divYieldPretax)
        divYieldAftertax = c.decodeLossyDouble(forKey: .divYieldAftertax)
            ?? divYieldPretax.map { $0 * (1.0 - divTaxRate) }
        let rawBBYield = c.decodeLossyDouble(forKey: .buybackYieldTTM)
        buybackYieldTTM = rawBBYield ?? (ahMcapHKD != nil ? 0.0 : nil)
        totalYieldAftertax = c.decodeLossyDouble(forKey: .totalYieldAftertax)
            ?? {
                if divYieldAftertax == nil && buybackYieldTTM == nil { return nil }
                return (divYieldAftertax ?? 0) + (buybackYieldTTM ?? 0)
            }()
        isSpecialDivSuspect = c.decodeLossyBool(forKey: .isSpecialDivSuspect) ?? ((divYieldPretax ?? 0) >= 15.0)
        isExtremeFcfOutlier = c.decodeLossyBool(forKey: .isExtremeFcfOutlier) ?? {
            guard let f = fcfYieldPct else { return false }
            return abs(f) >= 80.0
        }()

        issuedShares = c.decodeLossyDouble(forKey: .issuedShares) ?? sc?.issuedShares
        strictNetCashHKD = c.decodeLossyDouble(forKey: .strictNetCashHKD) ?? sc?.netCashHKD
        strictFCFHKD = c.decodeLossyDouble(forKey: .strictFCFHKD)
        anchorMetric = c.decodeLossyString(forKey: .anchorMetric) ?? sc?.anchorMetric
        anchorValHKD = c.decodeLossyDouble(forKey: .anchorValHKD) ?? sc?.anchorValHKD
        bearMultiple = c.decodeLossyDouble(forKey: .bearMultiple) ?? sc?.bearMult ?? 10.0
        baseMultiple = c.decodeLossyDouble(forKey: .baseMultiple) ?? sc?.baseMult ?? 12.0
        bullMultiple = c.decodeLossyDouble(forKey: .bullMultiple) ?? sc?.bullMult ?? 15.0
        bearTargetHKD = c.decodeLossyDouble(forKey: .bearTargetHKD) ?? sc?.bear
        baseTargetHKD = c.decodeLossyDouble(forKey: .baseTargetHKD) ?? sc?.base
        bullTargetHKD = c.decodeLossyDouble(forKey: .bullTargetHKD) ?? sc?.bull
    }

    func scenarioPricePerShare(multiple: Double, earningsScale: Double, isFinancial: Bool) -> Double? {
        guard let anchor = anchorValHKD, anchor > 0,
              let shares = issuedShares, shares > 0 else { return nil }
        let equityValue = anchor * earningsScale * multiple + (isFinancial ? 0 : (strictNetCashHKD ?? 0))
        return max(0, equityValue / shares)
    }
}

struct CompanyFinancials: Identifiable, Hashable, Decodable {
    let code: String
    let nameZh: String
    let orgType: String
    let isFinancial: Bool
    let isReit: Bool
    let hasStatements: Bool
    let isDelisted: Bool
    let tableCurrency: String
    let currLabel: String
    let fyEnd: String?
    let secTypeZh: String
    let divTaxRate: Double
    let redLines: [String]
    let income: [IncomeStatementRow]
    let balance: [BalanceSheetRow]
    let cashflow: [CashFlowRow]
    let valuation: ValuationSnapshot?
    let provenance: String

    var id: String { code }

    enum CodingKeys: String, CodingKey {
        case code, income, balance, cashflow, val, valuation, provenance
        case i, b, c, y
        case nameZh = "name_zh"
        case orgType = "org_type"
        case isFinancial = "is_financial"
        case isReit = "is_reit"
        case hasStatements = "has_statements"
        case isDelisted = "is_delisted"
        case tableCurrency = "table_currency"
        case currLabel = "curr_label"
        case fyEnd = "fy_end"
        case curr
        case secTypeZh = "sec_type_zh"
        case divTaxRate = "div_tax_rate"
        case redLines = "red_lines"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawCode = container.decodeLossyString(forKey: .code) ?? ""
        code = rawCode.count < 5 && !rawCode.isEmpty
            ? String(repeating: "0", count: 5 - rawCode.count) + rawCode
            : rawCode
        nameZh = container.decodeLossyString(forKey: .nameZh) ?? code
        orgType = container.decodeLossyString(forKey: .orgType) ?? "一般企業"
        isFinancial = container.decodeLossyBool(forKey: .isFinancial)
            ?? (orgType.contains("银行") || orgType.contains("銀行") || orgType.contains("保险") || orgType.contains("保險"))
        isReit = container.decodeLossyBool(forKey: .isReit) ?? orgType.uppercased().contains("REIT")
        isDelisted = container.decodeLossyBool(forKey: .isDelisted) ?? false
        let decodedCurr = container.decodeLossyString(forKey: .tableCurrency)
            ?? container.decodeLossyString(forKey: .curr)
            ?? "HKD"
        tableCurrency = decodedCurr
        currLabel = container.decodeLossyString(forKey: .currLabel)
            ?? (decodedCurr == "RMB" || decodedCurr == "CNY" ? "人民幣 (RMB)" : "港元 (\(decodedCurr))")
        fyEnd = container.decodeLossyString(forKey: .fyEnd)
        valFallbackSecType: do {
            let v = (try? container.decodeIfPresent(ValuationSnapshot.self, forKey: .val))
                ?? (try? container.decodeIfPresent(ValuationSnapshot.self, forKey: .valuation))
                ?? (try? container.decodeIfPresent(ValuationSnapshot.self, forKey: .y))
            valuation = v
            secTypeZh = container.decodeLossyString(forKey: .secTypeZh) ?? v?.secTypeZh ?? "非H股"
            divTaxRate = container.decodeLossyDouble(forKey: .divTaxRate) ?? v?.divTaxRate ?? (secTypeZh == "H股" || secTypeZh == "紅籌股" ? 0.10 : 0.0)
        }
        redLines = (try? container.decodeIfPresent([String].self, forKey: .redLines)) ?? []
        let inc = (try? container.decodeIfPresent([IncomeStatementRow].self, forKey: .income))
            ?? (try? container.decodeIfPresent([IncomeStatementRow].self, forKey: .i))
            ?? []
        let bal = (try? container.decodeIfPresent([BalanceSheetRow].self, forKey: .balance))
            ?? (try? container.decodeIfPresent([BalanceSheetRow].self, forKey: .b))
            ?? []
        let cf = (try? container.decodeIfPresent([CashFlowRow].self, forKey: .cashflow))
            ?? (try? container.decodeIfPresent([CashFlowRow].self, forKey: .c))
            ?? []
        income = inc
        balance = bal
        cashflow = cf
        hasStatements = container.decodeLossyBool(forKey: .hasStatements)
            ?? (!inc.isEmpty || !bal.isEmpty || !cf.isEmpty)
        provenance = container.decodeLossyString(forKey: .provenance)
            ?? "Tier-2 結構化財報數據（待核實港交所官方年報原件頁碼）"
    }

    var latestAnnualFCF: Double? {
        cashflow.last(where: { $0.period.count == 4 && $0.strictFCF != nil })?.strictFCF
            ?? cashflow.last?.strictFCF
    }

    var latestStrictNetCash: Double? {
        balance.last(where: { $0.strictNetCash != nil })?.strictNetCash
    }
}

struct Financials5YResponse: Decodable {
    let updatedAtHKT: String
    let unit: String
    let provenance: String
    let companies: [String: CompanyFinancials]

    enum CodingKeys: String, CodingKey {
        case updatedAtHKT = "updated_at_hkt"
        case unit, provenance, companies, data
    }

    init(from decoder: Decoder) throws {
        if let c = try? decoder.container(keyedBy: CodingKeys.self),
           (c.contains(.companies) || c.contains(.data)) {
            updatedAtHKT = c.decodeLossyString(forKey: .updatedAtHKT) ?? ""
            unit = c.decodeLossyString(forKey: .unit) ?? "百萬元"
            provenance = c.decodeLossyString(forKey: .provenance)
                ?? "Tier-2 結構化財報數據（待核實港交所官方年報原件頁碼）"
            let rawDict = (try? c.decodeIfPresent([String: CompanyFinancials].self, forKey: .companies))
                ?? (try? c.decodeIfPresent([String: CompanyFinancials].self, forKey: .data))
                ?? [:]
            var normalized: [String: CompanyFinancials] = [:]
            for (k, v) in rawDict {
                let code5 = k.count < 5 ? String(repeating: "0", count: 5 - k.count) + k : k
                normalized[code5] = v
            }
            companies = normalized
        } else {
            updatedAtHKT = ""
            unit = "百萬元"
            provenance = "Tier-2 結構化財報數據（待核實港交所官方年報原件頁碼）"
            companies = [:]
        }
    }
}

// MARK: - 6. Screener Enums

enum ScreenerWindow: String, CaseIterable, Identifiable {
    case last5d = "近5日"
    case last20d = "近20日"
    case last60d = "近60日"
    case y2026 = "2026至今"
    case y2025 = "2025全年"
    case y2024 = "2024全年"
    case all2024 = "2024至今"

    var id: String { rawValue }
}

enum ScreenerPreset: String, CaseIterable, Identifiable {
    case none = "全部"
    case discountToVWAP = "低於回購均價折讓"
    case totalYield8 = "稅後息+回購>=8%"
    case netCashPosFCF = "嚴格淨現金+正FCF"
    case near10PctCap = "逼近10%授權上限"

    var id: String { rawValue }
}

enum ScreenerSortOption: String, CaseIterable, Identifiable {
    case amountDesc = "回購金額（高至低）"
    case totalYieldDesc = "稅後總回報率"
    case discountDesc = "較均價折讓幅度"
    case cumPctDesc = "授權累計比例"
    case streakDesc = "連買交易日"

    var id: String { rawValue }
}
