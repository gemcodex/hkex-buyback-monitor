import Foundation
import SwiftUI
import UIKit

@MainActor
final class ProDatabaseService: ObservableObject {
    static let baseURLString = "https://gemcodex.github.io/hkex-buyback-monitor/data/"

    @Published private(set) var historyIndex: HistoryIndex?
    @Published private(set) var companies: [CompanySummary] = []
    @Published private(set) var companiesByCode: [String: CompanySummary] = [:]
    @Published private(set) var dailyChanges: DailyChangesResponse?
    @Published private(set) var financialsResponse: Financials5YResponse?
    @Published private(set) var financialsByCode: [String: CompanyFinancials] = [:]
    @Published private(set) var historyRowsByCode: [String: [HistoryBuybackRow]] = [:]
    @Published private(set) var historyRowsByDate: [String: [HistoryBuybackRow]] = [:]
    @Published private(set) var loadedYears: Set<Int> = []
    @Published private(set) var isSyncing: Bool = false
    @Published private(set) var isLoadingFullHistory: Bool = false
    @Published private(set) var lastSyncMessage: String?
    @Published private(set) var errorMessage: String?
    @Published private(set) var watchlist: Set<String> = []

    private let session: URLSession
    private let cacheDir: URL
    private let metadataKey = "ProDatabaseLastUpdatedHKT"
    private let watchlistKey = "hkex_buyback_watchlist_v1"

    var allTradingDates: [String] {
        if let idxDates = historyIndex?.allTradingDates, !idxDates.isEmpty {
            return idxDates
        }
        return historyRowsByDate.keys.sorted()
    }

    var fxToHKD: [String: Double] {
        historyIndex?.fxToHKD ?? [
            "HKD": 1.0, "RMB": 1.17, "CNY": 1.17, "USD": 7.84, "GBP": 10.02, "EUR": 8.39, "MYR": 1.72
        ]
    }

    var totalRecordsCount: Int {
        if let idx = historyIndex, idx.totalRows > 0 { return idx.totalRows }
        return historyRowsByDate.values.reduce(0) { $0 + $1.count }
    }

    var totalCompaniesCount: Int {
        if let idx = historyIndex, idx.totalCompanies > 0 { return idx.totalCompanies }
        return companies.count
    }

    var coverageSpanText: String {
        let first = historyIndex?.firstTradingDate ?? allTradingDates.first ?? "2024-01-02"
        let last = historyIndex?.latestTradingDate ?? allTradingDates.last ?? "—"
        return "\(first) 至 \(last)"
    }

    var lastUpdatedHKT: String {
        if let ts = historyIndex?.updatedAtHKT, !ts.isEmpty { return ts }
        if let ts = financialsResponse?.updatedAtHKT, !ts.isEmpty { return ts }
        return "尚未同步"
    }

    func isWatched(_ code: String) -> Bool {
        watchlist.contains(code)
    }

    func toggleWatchlist(_ code: String) {
        if watchlist.contains(code) {
            watchlist.remove(code)
        } else {
            watchlist.insert(code)
        }
        UserDefaults.standard.set(Array(watchlist).sorted(), forKey: watchlistKey)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 60
        cfg.requestCachePolicy = .returnCacheDataElseLoad
        cfg.httpAdditionalHeaders = [
            "Accept-Encoding": "gzip, deflate",
            "User-Agent": "HKEXBuybackMonitorPro-iOS/2.1"
        ]
        self.session = URLSession(configuration: cfg)

        let baseCache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let dir = baseCache.appendingPathComponent("HKEXBuybackProData", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.cacheDir = dir

        if let saved = UserDefaults.standard.stringArray(forKey: watchlistKey) {
            self.watchlist = Set(saved)
        }

        loadCachedFromDisk()
    }

    // MARK: - Startup & Sync

    func initialLoad() async {
        // Disk cache is already loaded in init(); now check remote updated_at_hkt silently
        await syncAll(force: historyIndex == nil || companies.isEmpty)
    }

    func syncAll(force: Bool = false) async {
        guard !isSyncing else { return }
        isSyncing = true
        errorMessage = nil
        defer { isSyncing = false }

        do {
            // 1. Fetch index first to check updated_at_hkt
            let indexData = try await fetchData(filename: "history_index.json", bypassCache: true)
            let remoteIndex = try JSONDecoder().decode(HistoryIndex.self, from: indexData)
            let prevStamp = UserDefaults.standard.string(forKey: metadataKey) ?? ""
            let needsRefresh = force || prevStamp != remoteIndex.updatedAtHKT || companies.isEmpty

            try saveToDisk(data: indexData, filename: "history_index.json")
            self.historyIndex = remoteIndex

            guard needsRefresh else {
                lastSyncMessage = "已是最新版本（\(remoteIndex.updatedAtHKT)）"
                return
            }

            // 2. Fetch core datasets concurrently
            async let compTask = fetchDataOptional(filename: "companies_summary.json", bypassCache: true)
            async let changesTask = fetchDataOptional(filename: "daily_changes.json", bypassCache: true)
            async let finTask = fetchDataOptional(filename: "financials_5y.json", bypassCache: true)

            let (compData, changesData, finData) = await (compTask, changesTask, finTask)

            if let compData {
                try? saveToDisk(data: compData, filename: "companies_summary.json")
                applyCompaniesData(compData)
            }
            if let changesData {
                try? saveToDisk(data: changesData, filename: "daily_changes.json")
                applyDailyChangesData(changesData)
            }
            if let finData {
                try? saveToDisk(data: finData, filename: "financials_5y.json")
                applyFinancialsData(finData)
            }

            // 3. Load latest year shard immediately for snappy detail charts & comparison
            if let latestShard = remoteIndex.shards.sorted(by: { $0.year > $1.year }).first {
                await ensureYearLoaded(latestShard.year, filename: latestShard.file, force: force)
            }

            UserDefaults.standard.set(remoteIndex.updatedAtHKT, forKey: metadataKey)
            lastSyncMessage = "已完成同步：\(remoteIndex.totalCompanies) 隻股份 · \(remoteIndex.totalRows) 筆紀錄"
        } catch {
            if historyIndex == nil {
                errorMessage = "離線或暫未能連線資料庫：\(error.localizedDescription)"
            } else {
                lastSyncMessage = "目前顯示本機離線快取（未能連線更新）"
            }
        }
    }

    func ensureAllHistoryShardsLoaded() async {
        guard !isLoadingFullHistory else { return }
        let shards = historyIndex?.shards ?? []
        let missing = shards.filter { !loadedYears.contains($0.year) }
        guard !missing.isEmpty else { return }

        isLoadingFullHistory = true
        defer { isLoadingFullHistory = false }

        for shard in missing.sorted(by: { $0.year > $1.year }) {
            await ensureYearLoaded(shard.year, filename: shard.file, force: false)
        }
    }

    func ensureYearLoaded(_ year: Int, filename: String? = nil, force: Bool = false) async {
        if !force && loadedYears.contains(year) { return }
        let file = filename ?? "history_\(year).json"

        // Try disk first if not forced
        if !force, let cached = readFromDisk(filename: file) {
            decodeAndMergeShard(data: cached, year: year)
            return
        }

        if let data = await fetchDataOptional(filename: file, bypassCache: force) {
            try? saveToDisk(data: data, filename: file)
            decodeAndMergeShard(data: data, year: year)
        }
    }

    func historyRows(for code: String) -> [HistoryBuybackRow] {
        historyRowsByCode[code] ?? []
    }

    // MARK: - Arbitrary Day A vs Day B Signal Engine

    func computeComparison(targetDate: String, compareDate: String) -> DayChangesSnapshot {
        // Fast path: if comparing against the immediately preceding date and precomputed snapshot exists
        if let snap = dailyChanges?.snapshotsByDate[targetDate],
           snap.compareDate == compareDate || compareDate.isEmpty {
            return snap
        }

        let dates = allTradingDates
        guard let targetIdx = dates.firstIndex(of: targetDate) else {
            return DayChangesSnapshot(
                targetDate: targetDate,
                compareDate: compareDate,
                newlyInitiated: [],
                resumed: [],
                continuing: [],
                stopped1d: [],
                pausedRegular: [],
                isCustomComparison: false
            )
        }
        let cmpIdx = dates.firstIndex(of: compareDate) ?? max(0, targetIdx - 1)
        let isCustom = cmpIdx != targetIdx - 1

        struct AggInfo {
            var amountHKD: Double = 0
            var shares: Int = 0
            var hkAmt: Double = 0
            var hkAmtHKD: Double = 0
            var hkShares: Int = 0
            var aAmt: Double = 0
            var aShares: Int = 0
            var hasHK: Bool = false
            var hasA: Bool = false
            var hkCurr: String = "HKD"
            var aCurr: String = "RMB"
            var curr: String = "HKD"
            var cumPct: Double? = nil
            var nameZh: String = ""
            var companyEn: String = ""

            var isAOnly: Bool { hasA && !hasHK }
            var displayCurr: String { hasHK ? hkCurr : aCurr }
            var nativeVWAP: Double? {
                if hasHK && hkShares > 0 { return hkAmt / Double(hkShares) }
                if hasA && aShares > 0 { return aAmt / Double(aShares) }
                return nil
            }
            var vwapHKD: Double? {
                guard hasHK && hkShares > 0 else { return nil }
                return hkAmtHKD / Double(hkShares)
            }
        }

        // Aggregate per code on each date, keeping HK vs A share VWAP separated
        func aggByCode(on date: String) -> [String: AggInfo] {
            var map: [String: AggInfo] = [:]
            for r in historyRowsByDate[date] ?? [] {
                var cur = map[r.code] ?? AggInfo(curr: r.currency, nameZh: r.nameZh, companyEn: r.companyEn)
                cur.amountHKD += r.amountHKD
                cur.shares += r.shares
                if r.isAShare {
                    cur.hasA = true
                    cur.aCurr = r.currency
                    cur.aAmt += r.amount
                    cur.aShares += r.shares
                } else {
                    cur.hasHK = true
                    cur.hkCurr = r.currency
                    cur.hkAmt += r.amount
                    cur.hkAmtHKD += r.amountHKD
                    cur.hkShares += r.shares
                }
                if let p = r.cumPct { cur.cumPct = p }
                cur.curr = cur.displayCurr
                if cur.nameZh.isEmpty { cur.nameZh = r.nameZh }
                if cur.companyEn.isEmpty { cur.companyEn = r.companyEn }
                map[r.code] = cur
            }
            return map
        }

        let targetMap = aggByCode(on: targetDate)
        let compareMap = aggByCode(on: compareDate)

        // Build active date sets for lookback windows
        func activeCodes(from offsetStart: Int, to offsetEnd: Int) -> Set<String> {
            let lo = max(0, targetIdx - offsetEnd)
            let hi = min(dates.count - 1, targetIdx - offsetStart)
            guard lo <= hi else { return [] }
            var codes: Set<String> = []
            for i in lo...hi {
                for r in historyRowsByDate[dates[i]] ?? [] {
                    codes.insert(r.code)
                }
            }
            return codes
        }

        let prev4 = activeCodes(from: 1, to: 4)
        let prev5 = activeCodes(from: 1, to: 5)
        let prev6to60 = activeCodes(from: 6, to: 60)
        let prev1to60 = activeCodes(from: 1, to: 60)

        func streakEnding(at dateIdx: Int, code: String) -> Int {
            var s = 0
            var i = dateIdx
            while i >= 0 {
                let d = dates[i]
                if (historyRowsByDate[d] ?? []).contains(where: { $0.code == code }) {
                    s += 1
                    i -= 1
                } else {
                    break
                }
            }
            return s
        }

        func lastActiveIndexBefore(_ dateIdx: Int, code: String, maxLookback: Int = 120) -> Int? {
            let lo = max(0, dateIdx - maxLookback)
            guard dateIdx - 1 >= lo else { return nil }
            for i in stride(from: dateIdx - 1, through: lo, by: -1) {
                if (historyRowsByDate[dates[i]] ?? []).contains(where: { $0.code == code }) {
                    return i
                }
            }
            return nil
        }

        var newlyInitiated: [SignalEntry] = []
        var resumed: [SignalEntry] = []
        var continuing: [SignalEntry] = []
        var stopped1d: [SignalEntry] = []
        var pausedRegular: [SignalEntry] = []

        // 1. Active on targetDate -> newly_initiated / resumed / continuing (mutually exclusive)
        for (code, info) in targetMap {
            let prevInfo = compareMap[code]
            let prevAmt = prevInfo?.amountHKD
            let chgPct: Double? = {
                guard let pa = prevAmt, pa > 0 else { return nil }
                return (info.amountHKD - pa) / pa * 100.0
            }()
            let shChgPct: Double? = {
                guard let ps = prevInfo?.shares, ps > 0 else { return nil }
                return Double(info.shares - ps) / Double(ps) * 100.0
            }()

            if isCustom {
                if prevInfo == nil {
                    newlyInitiated.append(SignalEntry(
                        code: code,
                        nameZh: info.nameZh,
                        companyEn: info.companyEn,
                        amountHKD: info.amountHKD,
                        shares: info.shares,
                        vwap: info.nativeVWAP,
                        vwapHKD: info.vwapHKD,
                        curr: info.displayCurr,
                        isAOnly: info.isAOnly,
                        cumPct: info.cumPct,
                        streak: streakEnding(at: targetIdx, code: code),
                        reasonTag: "基準日 \(compareDate) 未回購，於 \(targetDate) 新進場"
                    ))
                } else {
                    let st = streakEnding(at: targetIdx, code: code)
                    continuing.append(SignalEntry(
                        code: code,
                        nameZh: info.nameZh,
                        companyEn: info.companyEn,
                        amountHKD: info.amountHKD,
                        prevAmountHKD: prevAmt,
                        amountChgPct: chgPct,
                        shares: info.shares,
                        sharesChgPct: shChgPct,
                        vwap: info.nativeVWAP,
                        vwapHKD: info.vwapHKD,
                        curr: info.displayCurr,
                        isAOnly: info.isAOnly,
                        cumPct: info.cumPct,
                        streak: st,
                        prevDate: compareDate,
                        isAccelerating: (chgPct ?? 0) >= 20.0,
                        reasonTag: "於基準日與目標日均有回購"
                    ))
                }
            } else if !prev1to60.contains(code) {
                let priorRows = (historyRowsByCode[code] ?? []).filter { $0.tradingDate < targetDate }
                let isFirst = priorRows.isEmpty
                let prevMaxPct = priorRows.compactMap(\.cumPct).max()
                let isNewMandate = (info.cumPct != nil && prevMaxPct != nil && info.cumPct! < prevMaxPct!)
                newlyInitiated.append(SignalEntry(
                    code: code,
                    nameZh: info.nameZh,
                    companyEn: info.companyEn,
                    amountHKD: info.amountHKD,
                    shares: info.shares,
                    vwap: info.nativeVWAP,
                    vwapHKD: info.vwapHKD,
                    curr: info.displayCurr,
                    isAOnly: info.isAOnly,
                    cumPct: info.cumPct,
                    streak: 1,
                    isFirstSince2024: isFirst,
                    isNewMandate: isNewMandate,
                    reasonTag: isFirst ? "2024 年以來首次回購" : (isNewMandate ? "新授權週期啟動" : "停手逾 60 日後重新出手")
                ))
            } else if !prev5.contains(code) && prev6to60.contains(code) {
                let lastIdx = lastActiveIndexBefore(targetIdx, code: code)
                let gap = lastIdx.map { targetIdx - $0 - 1 } ?? 6
                let lastD = lastIdx.map { dates[$0] }
                resumed.append(SignalEntry(
                    code: code,
                    nameZh: info.nameZh,
                    companyEn: info.companyEn,
                    amountHKD: info.amountHKD,
                    shares: info.shares,
                    vwap: info.nativeVWAP,
                    vwapHKD: info.vwapHKD,
                    curr: info.displayCurr,
                    isAOnly: info.isAOnly,
                    cumPct: info.cumPct,
                    streak: 1,
                    gapDays: gap,
                    lastDate: lastD,
                    reasonTag: "休整 \(gap) 個交易日後重啟"
                ))
            } else if prev4.contains(code) {
                let st = streakEnding(at: targetIdx, code: code)
                let isAcc = (chgPct ?? 0) >= 20.0
                continuing.append(SignalEntry(
                    code: code,
                    nameZh: info.nameZh,
                    companyEn: info.companyEn,
                    amountHKD: info.amountHKD,
                    prevAmountHKD: prevAmt,
                    amountChgPct: chgPct,
                    shares: info.shares,
                    sharesChgPct: shChgPct,
                    vwap: info.nativeVWAP,
                    vwapHKD: info.vwapHKD,
                    curr: info.displayCurr,
                    isAOnly: info.isAOnly,
                    cumPct: info.cumPct,
                    streak: st,
                    prevDate: compareDate,
                    isAccelerating: isAcc,
                    reasonTag: isAcc ? "單日金額加碼逾 20%" : "連續回購第 \(st) 個交易日"
                ))
            } else {
                resumed.append(SignalEntry(
                    code: code,
                    nameZh: info.nameZh,
                    companyEn: info.companyEn,
                    amountHKD: info.amountHKD,
                    shares: info.shares,
                    vwap: info.nativeVWAP,
                    vwapHKD: info.vwapHKD,
                    curr: info.displayCurr,
                    isAOnly: info.isAOnly,
                    cumPct: info.cumPct,
                    streak: 1,
                    gapDays: 4,
                    reasonTag: "間隔 4 個交易日後恢復"
                ))
            }
        }

        // 2. stopped_1d: active on compareDate, NOT active on targetDate
        for (code, info) in compareMap where targetMap[code] == nil {
            let stBefore = streakEnding(at: cmpIdx, code: code)
            let reason = (info.cumPct ?? 0) >= 0.085
                ? "授權額度逼近 10% 上限"
                : (isCustom ? "於 \(compareDate) 有回購，於 \(targetDate) 退場" : "較對比日暫停一日（留意股價波動或靜默期）")
            stopped1d.append(SignalEntry(
                code: code,
                nameZh: info.nameZh,
                companyEn: info.companyEn,
                amountHKD: info.amountHKD,
                prevAmountHKD: info.amountHKD,
                shares: info.shares,
                vwap: info.nativeVWAP,
                vwapHKD: info.vwapHKD,
                curr: info.displayCurr,
                isAOnly: info.isAOnly,
                cumPct: info.cumPct,
                streak: stBefore,
                gapDays: 1,
                lastDate: compareDate,
                reasonTag: reason
            ))
        }

        // 3. paused_regular: absent 5..45 trading days up to targetDate AND >= 3 active days in prior 30d window
        let active5d = activeCodes(from: 0, to: 4)
        let active45d = activeCodes(from: 5, to: 45)
        for code in active45d where !active5d.contains(code) && compareMap[code] == nil {
            guard let lastIdx = lastActiveIndexBefore(targetIdx, code: code, maxLookback: 45) else { continue }
            let pausedDays = targetIdx - lastIdx
            guard pausedDays >= 5 && pausedDays <= 45 else { continue }

            var activeIn30 = 0
            let wLo = max(0, lastIdx - 29)
            for i in wLo...lastIdx {
                if (historyRowsByDate[dates[i]] ?? []).contains(where: { $0.code == code }) {
                    activeIn30 += 1
                }
            }
            guard activeIn30 >= 3 else { continue }
            let lastD = dates[lastIdx]
            let lastRows = (historyRowsByDate[lastD] ?? []).filter { $0.code == code }
            var info = AggInfo()
            for r in lastRows {
                info.amountHKD += r.amountHKD
                info.shares += r.shares
                if r.isAShare {
                    info.hasA = true; info.aCurr = r.currency; info.aAmt += r.amount; info.aShares += r.shares
                } else {
                    info.hasHK = true; info.hkCurr = r.currency; info.hkAmt += r.amount; info.hkAmtHKD += r.amountHKD; info.hkShares += r.shares
                }
                if let p = r.cumPct { info.cumPct = p }
            }
            let firstRow = lastRows.first
            let reason = (info.cumPct ?? 0) >= 0.085
                ? "授權額度逼近 10% 上限"
                : "連續停手 \(pausedDays) 個交易日（留意業績靜默期／價格溢價）"

            pausedRegular.append(SignalEntry(
                code: code,
                nameZh: firstRow?.nameZh ?? companiesByCode[code]?.nameZh ?? code,
                companyEn: firstRow?.companyEn ?? companiesByCode[code]?.companyEn ?? "",
                amountHKD: info.amountHKD,
                shares: info.shares,
                vwap: info.nativeVWAP,
                vwapHKD: info.vwapHKD,
                curr: info.displayCurr,
                isAOnly: info.isAOnly,
                cumPct: info.cumPct,
                gapDays: pausedDays,
                lastDate: lastD,
                recent30dDays: activeIn30,
                reasonTag: reason
            ))
        }

        newlyInitiated.sort { $0.amountHKD > $1.amountHKD }
        resumed.sort { $0.amountHKD > $1.amountHKD }
        continuing.sort { $0.amountHKD > $1.amountHKD }
        stopped1d.sort { $0.amountHKD > $1.amountHKD }
        pausedRegular.sort { ($0.recent30dDays ?? 0, $0.amountHKD) > ($1.recent30dDays ?? 0, $1.amountHKD) }

        return DayChangesSnapshot(
            targetDate: targetDate,
            compareDate: compareDate,
            newlyInitiated: newlyInitiated,
            resumed: resumed,
            continuing: continuing,
            stopped1d: stopped1d,
            pausedRegular: pausedRegular,
            isCustomComparison: isCustom
        )
    }

    // MARK: - CSV Export for Screener

    func exportScreenerCSV(items: [CompanySummary], window: ScreenerWindow) throws -> URL {
        var lines: [String] = [
            "股號,繁中名稱,英文名稱,市場口徑,\(window.rawValue)回購額_HKD,回購日數,窗口港股VWAP_HKD,最新累計比例_%,註銷比例_%,連買日數,最後回購日,稅後總回報率_%,紅線標籤"
        ]
        for c in items {
            let fin = financialsByCode[c.code]
            let val = fin?.valuation
            let nameSafe = "\"\(c.nameZh.replacingOccurrences(of: "\"", with: "\"\""))\""
            let enSafe = "\"\(c.companyEn.replacingOccurrences(of: "\"", with: "\"\""))\""
            let vwapStr = c.hkVwap(for: window).map { String(format: "%.2f", $0) } ?? ""
            let cumStr = c.latestCumPct.map { String(format: "%.4f", $0 * 100) } ?? ""
            let cancelStr = c.cancelRatio.map { String(format: "%.1f", $0 * 100) } ?? ""
            let totY = val?.totalYieldAftertax.map { String(format: "%.2f", $0) } ?? ""
            let red = "\"\((fin?.redLines ?? []).joined(separator: "|"))\""
            lines.append("\(c.code),\(nameSafe),\(enSafe),\(c.marketScope),\(Int(c.amount(for: window).rounded())),\(c.days(for: window)),\(vwapStr),\(cumStr),\(cancelStr),\(c.activeStreak),\(c.lastDate),\(totY),\(red)")
        }
        let csv = "\u{FEFF}" + lines.joined(separator: "\n")
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("HKEXBuybackExports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("HKEX_回購篩選_\(window.rawValue).csv")
        try Data(csv.utf8).write(to: url, options: .atomic)
        return url
    }

    // MARK: - Networking & Disk Cache Helpers

    private func fetchData(filename: String, bypassCache: Bool) async throws -> Data {
        guard let url = URL(string: Self.baseURLString + filename) else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.cachePolicy = bypassCache ? .reloadIgnoringLocalCacheData : .returnCacheDataElseLoad
        let (data, resp) = try await session.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return data
    }

    private func fetchDataOptional(filename: String, bypassCache: Bool) async -> Data? {
        try? await fetchData(filename: filename, bypassCache: bypassCache)
    }

    private func saveToDisk(data: Data, filename: String) throws {
        let url = cacheDir.appendingPathComponent(filename)
        try data.write(to: url, options: .atomic)
    }

    private func readFromDisk(filename: String) -> Data? {
        let url = cacheDir.appendingPathComponent(filename)
        return try? Data(contentsOf: url)
    }

    private func loadCachedFromDisk() {
        if let idxData = readFromDisk(filename: "history_index.json"),
           let idx = try? JSONDecoder().decode(HistoryIndex.self, from: idxData) {
            historyIndex = idx
        }
        if let compData = readFromDisk(filename: "companies_summary.json") {
            applyCompaniesData(compData)
        }
        if let changesData = readFromDisk(filename: "daily_changes.json") {
            applyDailyChangesData(changesData)
        }
        if let finData = readFromDisk(filename: "financials_5y.json") {
            applyFinancialsData(finData)
        }
        if let shards = historyIndex?.shards {
            for s in shards {
                if let shardData = readFromDisk(filename: s.file) {
                    decodeAndMergeShard(data: shardData, year: s.year)
                }
            }
        }
    }

    private func applyCompaniesData(_ data: Data) {
        if let decoded = try? JSONDecoder().decode(CompaniesSummaryResponse.self, from: data) {
            companies = decoded.companies
            var map: [String: CompanySummary] = [:]
            for c in decoded.companies { map[c.code] = c }
            companiesByCode = map
        }
    }

    private func applyDailyChangesData(_ data: Data) {
        if let decoded = try? JSONDecoder().decode(DailyChangesResponse.self, from: data) {
            dailyChanges = decoded
        }
    }

    private func applyFinancialsData(_ data: Data) {
        if let decoded = try? JSONDecoder().decode(Financials5YResponse.self, from: data) {
            financialsResponse = decoded
            financialsByCode = decoded.companies
        }
    }

    private func decodeAndMergeShard(data: Data, year: Int) {
        guard let payload = try? JSONDecoder().decode(HistoryShardPayload.self, from: data) else { return }
        let rows = payload.decodeRows(fxToHKD: fxToHKD)
        guard !rows.isEmpty else { return }

        // Remove old entries for this year before inserting fresh rows
        var byCode = historyRowsByCode
        var byDate = historyRowsByDate

        let yearPrefix = "\(year)-"
        for (code, arr) in byCode {
            if arr.contains(where: { $0.tradingDate.hasPrefix(yearPrefix) }) {
                byCode[code] = arr.filter { !$0.tradingDate.hasPrefix(yearPrefix) }
            }
        }
        for key in byDate.keys where key.hasPrefix(yearPrefix) {
            byDate.removeValue(forKey: key)
        }

        for r in rows {
            byCode[r.code, default: []].append(r)
            byDate[r.tradingDate, default: []].append(r)
        }

        for code in byCode.keys {
            byCode[code]?.sort { $0.tradingDate < $1.tradingDate }
        }

        historyRowsByCode = byCode
        historyRowsByDate = byDate
        loadedYears.insert(year)
    }
}
