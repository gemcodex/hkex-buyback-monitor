import Charts
import SwiftUI
import UIKit

struct BuybackDetailSheet: View {
    let code: String
    var record: BuybackRecord? = nil
    var quote: LiveStockQuote? = nil
    var buybackMcapRatio: Double? = nil

    @EnvironmentObject private var proDB: ProDatabaseService
    @EnvironmentObject private var subscription: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    @State private var scenarioMultiple: Double = 12.0
    @State private var scenarioScale: Double = 1.0
    @State private var showInHKD: Bool = true
    @State private var didInitSliders = false
    @State private var copiedCodeNotice = false
    @State private var showingPaywall = false

    init(record: BuybackRecord, quote: LiveStockQuote? = nil, buybackMcapRatio: Double? = nil) {
        self.code = record.code
        self.record = record
        self.quote = quote
        self.buybackMcapRatio = buybackMcapRatio
    }

    init(code: String) {
        self.code = code
        self.record = nil
        self.quote = nil
        self.buybackMcapRatio = nil
    }

    private var summary: CompanySummary? {
        proDB.companiesByCode[code]
    }

    private var financials: CompanyFinancials? {
        proDB.financialsByCode[code]
    }

    private var historyRows: [HistoryBuybackRow] {
        proDB.historyRows(for: code)
    }

    private var displayNameZh: String {
        record?.nameZh ?? summary?.nameZh ?? financials?.nameZh ?? code
    }

    private var displayNameEn: String {
        record?.companyEn ?? summary?.companyEn ?? ""
    }

    private var unit: String {
        BuybackFormatter.currencyUnitZh(record?.currency ?? summary?.lastCurr ?? "HKD")
    }

    private func fxRate(for fin: CompanyFinancials) -> Double {
        showInHKD ? (proDB.fxToHKD[fin.tableCurrency.uppercased()] ?? 1.0) : 1.0
    }

    private func unitSuffix(for fin: CompanyFinancials) -> String {
        showInHKD ? "億港元" : "億\(BuybackFormatter.currencyUnitZh(fin.tableCurrency))"
    }

    private func displayMoneyYi(_ value: Double?, fin: CompanyFinancials) -> String {
        guard let value, value.isFinite else { return "—" }
        return ProFormat.moneyYi(fromMillions: value * fxRate(for: fin), unitSuffix: unitSuffix(for: fin))
    }

    private var liveRows: [(String, String)] {
        if let q = quote {
            let sign = q.changePct >= 0 ? "+" : ""
            let ratioStr = buybackMcapRatio.map {
                String(format: "%.2f bps（%.4f%%）", $0 * 10000.0, $0 * 100.0)
            } ?? "—"
            return [
                ("即時股價", "\(ProFormat.currencyCodePrefix(q.currency))\(BuybackFormatter.formatPrice(q.price)) (\(sign)\(String(format: "%.2f%%", q.changePct)))"),
                ("即時總市值", BuybackFormatter.formatMktCapYi(q.totalMktCapYi, currency: q.currency)),
                ("港股流通市值", BuybackFormatter.formatMktCapYi(q.hkMktCapYi, currency: q.currency)),
                ("當日回購佔現時總市值", ratioStr),
                ("報價更新時間", q.quoteTime),
            ]
        }
        if let v = financials?.valuation {
            return [
                ("最新股價", ProFormat.priceHKD(v.priceHKD)),
                ("A+H 總市值", ProFormat.moneyHKD(v.ahMcapHKD)),
                ("港股流通市值", ProFormat.moneyHKD(v.hkMcapHKD)),
                ("全期回購額（HKD 等值）", ProFormat.moneyHKD(summary?.amountAllHKD)),
            ]
        }
        return [("股價與市值", "待同步最新行情…")]
    }

    private var recordRows: [(String, String)] {
        guard let record else { return [] }
        let lo = record.lowPrice ?? record.highPrice
        let cumSharesDisplay: String
        if let n = record.cumulativeSharesInt {
            cumSharesDisplay = "\(BuybackFormatter.formatInt(n)) 股"
        } else if let txt = record.cumulativeSharesText {
            cumSharesDisplay = txt
        } else {
            cumSharesDisplay = "—"
        }
        let vwapDisplay = record.vwap.map { String(format: "%@%.4f", ProFormat.currencyCodePrefix(record.currency), $0) } ?? "—"

        return [
            ("五位文字股號", record.code),
            ("繁體中文名稱", record.nameZh),
            ("官方英文名稱", record.companyEn),
            ("交易日期", record.tradingDateISO),
            ("證券類別", record.secType),
            ("累計比例", BuybackFormatter.formatPct(record.cumulativePct)),
            ("原幣總代價（整數）", "\(ProFormat.currencyCodePrefix(record.currency))\(BuybackFormatter.formatRoundedAmount(record.aggregatePrice)) \(unit)"),
            ("回購股數", "\(BuybackFormatter.formatInt(record.shares)) 股"),
            ("最高價", record.highPrice.map { "\(ProFormat.currencyCodePrefix(record.currency))\(BuybackFormatter.formatPrice($0))" } ?? "—"),
            ("最低價", lo.map { "\(ProFormat.currencyCodePrefix(record.currency))\(BuybackFormatter.formatPrice($0))" } ?? "—"),
            ("推算均價（VWAP）", vwapDisplay),
            ("幣種", record.currency),
            ("回購方式", record.method),
            ("擬註銷股數", BuybackFormatter.formatInt(record.forCancellation)),
            ("庫存股數", BuybackFormatter.formatInt(record.forTreasury)),
            ("授權下累計股數", cumSharesDisplay),
        ]
    }

    private var chartPoints: [BuybackChartPoint] {
        let hkRows = historyRows.filter { !$0.isAShare }
        let srcRows = hkRows.isEmpty ? historyRows : hkRows
        let useDaily = srcRows.count <= 45
        var grouped: [String: (amt: Double, shares: Int)] = [:]
        for r in srcRows {
            let key = useDaily ? r.tradingDate : String(r.tradingDate.prefix(7))
            var cur = grouped[key] ?? (0, 0)
            cur.amt += r.amountHKD
            cur.shares += r.shares
            grouped[key] = cur
        }
        return grouped.keys.sorted().map { key in
            let v = grouped[key]!
            return BuybackChartPoint(
                label: key,
                amountM: v.amt / 1_000_000.0,
                vwap: v.shares > 0 ? v.amt / Double(v.shares) : nil
            )
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Quick verified HKEX links & summary header
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(code)
                                .font(.caption.weight(.bold).monospacedDigit())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color("AccentColor").opacity(0.14))
                                .foregroundColor(Color("AccentColor"))
                                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            Text(displayNameZh)
                                .font(.headline)
                            Spacer()
                            if let s = summary, s.activeStreak >= 2 {
                                TagPill(text: "連買 \(s.activeStreak) 日", color: .blue)
                            }
                        }
                        if !displayNameEn.isEmpty {
                            Text(displayNameEn)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let s = summary {
                            MarketScopeBadge(
                                marketScope: s.marketScope,
                                hasPriceBreak: s.hasPriceBreak,
                                isDelisted: financials?.isDelisted ?? false
                            )
                        }
                    }

                    Link(destination: ProFormat.hkexQuoteURL(code: code)) {
                        Label("港交所即時報價與市況（\(code)）", systemImage: "chart.xyaxis.line")
                            .font(.subheadline.weight(.semibold))
                    }
                    Link(destination: ProFormat.hkexLatestSrrptURL(publishDate: record?.publishDate ?? proDB.historyIndex?.latestPublishDate)) {
                        Label("下載最新 SRRPT 官方回購日報（.xls）", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                    }
                    Link(destination: ProFormat.hkexSearchURL(code: code)) {
                        Label("開啟披露易公告搜尋（先複製股號）", systemImage: "safari.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    Button {
                        UIPasteboard.general.string = code
                        copiedCodeNotice = true
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        Label(copiedCodeNotice ? "已複製股號 \(code) 至剪貼簿" : "複製股號 \(code)（方便貼入披露易）", systemImage: copiedCodeNotice ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(copiedCodeNotice ? .green : Color("AccentColor"))
                    }
                }

                // Live quote / market cap
                Section("股價與市值對照") {
                    ForEach(liveRows, id: \.0) { label, value in
                        CompactKVRow(label: label, value: value)
                    }
                }

                // 2024-present Buyback History Chart
                Section(summary?.marketScope == "A_ONLY" ? "2024 至今 A 股回購趨勢（折合百萬港元）" : "2024 至今港股回購趨勢（百萬港元 / VWAP）") {
                    if !chartPoints.isEmpty {
                        Chart {
                            ForEach(chartPoints) { pt in
                                BarMark(
                                    x: .value("日期", pt.label),
                                    y: .value("回購額", pt.amountM)
                                )
                                .foregroundStyle(Color("AccentColor").opacity(0.72))
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 4))
                        }
                        .frame(height: 170)
                        .padding(.vertical, 4)

                        let vwapPts = chartPoints.filter { $0.vwap != nil }
                        if vwapPts.count >= 2 && !(summary?.hasPriceBreak ?? false) {
                            Chart(vwapPts) { pt in
                                LineMark(
                                    x: .value("日期", pt.label),
                                    y: .value("均價", pt.vwap ?? 0)
                                )
                                .foregroundStyle(Color.orange)
                                .interpolationMethod(.catmullRom)
                            }
                            .chartXAxis {
                                AxisMarks(values: .automatic(desiredCount: 4))
                            }
                            .frame(height: 110)
                            .padding(.vertical, 4)
                        }
                    } else {
                        Text(proDB.isLoadingFullHistory ? "正在載入歷史分片…" : "暫無此股份 2024–至今分片明細")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let s = summary {
                        CompactKVRow(label: "2024 至今累計回購（HKD）", value: ProFormat.moneyHKD(s.amountAllHKD))
                        CompactKVRow(label: "回購交易日數", value: "\(s.daysAll) 日（港股 \(s.hkDaysAll) 日 / 近5日 \(s.days5d) 日）")
                        if s.marketScope == "A_ONLY" {
                            CompactKVRow(label: "A 股均價（RMB）", value: s.aVwapRMB.map { "RMB \(BuybackFormatter.formatPrice($0))" } ?? "—")
                            Text("此股份僅披露 A 股回購，不計入港股 HKD 折讓計算。")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        } else {
                            CompactKVRow(label: "全期港股回購均價（HKD）", value: s.hkVwapAllHKD.map { BuybackFormatter.formatPrice($0) + " 港元" } ?? "—")
                            CompactKVRow(label: "2026 港股回購均價（HKD）", value: s.hkDays2026 > 0 ? (s.hkVwap2026HKD.map { BuybackFormatter.formatPrice($0) + " 港元" } ?? "—") : "2026 暫無港股回購")
                            if let aVwap = s.aVwapRMB {
                                CompactKVRow(label: "A 股部分均價（RMB）", value: "RMB \(BuybackFormatter.formatPrice(aVwap))")
                            }
                            if s.hasPriceBreak {
                                Text("偵測到跨期成交價斷層（疑似拆合股／除權），已停用自動折讓篩選以免誤判。")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                            }
                        }
                        if let cum = s.latestCumPct {
                            VStack(alignment: .leading, spacing: 6) {
                                CompactKVRow(label: "最新授權累計比例", value: ProFormat.ratioPct(cum, decimals: 4))
                                MandateGaugeBar(cumPct: cum)
                                if cum > 0.10 {
                                    Text("註：累計比例逾 10% 多屬港交所跨年度股東週年大會（AGM）授權邊界調整或特別授權所致，建議核對最新翌日披露報表。")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                }
                            }
                        }
                    }
                }

                // Pro Financial & Valuation section
                if let fin = financials {
                    if subscription.isProUnlocked || code == "00700" || code == "00883" {
                        financialsSection(fin)
                    } else {
                        Section("5 年 IFRS 財務、紅線與三情景估值") {
                            ProLockedBanner(
                                title: "解鎖 \(code) 完整財務估值",
                                subtitle: "包含嚴格淨現金、5 年 FCF 柱狀圖、4 項紅線檢查、香港稅後總回報與互動估值滑桿。",
                                onUpgrade: { showingPaywall = true }
                            )
                        }
                    }
                }

                // Original 13-col HKEX record rows if launched from Today tab
                if !recordRows.isEmpty {
                    Section("當日官方 13 欄中文明細") {
                        ForEach(recordRows, id: \.0) { label, value in
                            CompactKVRow(label: label, value: value)
                        }
                    }
                }

                Section {
                    Text("Tier-2 結構化財報數據，待核實港交所官方年報原件頁碼。回購數據源自港交所 SRRPT 官方報表。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("\(code) \(displayNameZh)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        proDB.toggleWatchlist(code)
                    } label: {
                        Image(systemName: proDB.isWatched(code) ? "star.fill" : "star")
                            .foregroundColor(proDB.isWatched(code) ? .orange : .secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallSheet()
            }
            .task {
                if !didInitSliders, let fin = financials {
                    scenarioMultiple = fin.valuation?.baseMultiple ?? 12.0
                    didInitSliders = true
                }
                await proDB.ensureAllHistoryShardsLoaded()
            }
        }
    }

    @ViewBuilder
    private func financialsSection(_ fin: CompanyFinancials) -> some View {
        // Red lines & after-tax yield
        Section("紅線核查與稅後股東回報（\(fin.secTypeZh)）") {
            if !fin.hasStatements {
                Label(
                    fin.isReit ? "房託基金（REIT）暫無標準三表，不適用紅線核查" : "暫無標準五年三表，不執行紅線核查",
                    systemImage: "info.circle.fill"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            } else if fin.redLines.isEmpty {
                Label("未觸發 4 大財務紅線", systemImage: "checkmark.shield.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.green)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(fin.redLines, id: \.self) { RedLineChip(label: $0) }
                    }
                }
            }

            if let val = fin.valuation {
                CompactKVRow(label: "財報原幣口徑", value: fin.currLabel)
                CompactKVRow(label: "稅前股息率", value: ProFormat.pct(val.divYieldPretax))
                CompactKVRow(label: "股息預扣稅（香港直接持有）", value: "\(Int((fin.divTaxRate * 100).rounded()))%")
                CompactKVRow(label: "稅後股息率", value: ProFormat.pct(val.divYieldAftertax))
                CompactKVRow(label: "TTM 回購收益率", value: ProFormat.pct(val.buybackYieldTTM))
                CompactKVRow(
                    label: "稅後總回報率（息＋回購）",
                    value: ProFormat.pct(val.totalYieldAftertax),
                    valueColor: (val.totalYieldAftertax ?? 0) >= 8 ? .orange : .primary
                )
            }
        }

        // 5Y FCF Chart
        Section("5 年嚴格自由現金流（單位：\(unitSuffix(for: fin))）") {
            Button(showInHKD ? "切換為原幣（\(fin.currLabel)）" : "切換為折合億港元（預設）") {
                showInHKD.toggle()
            }
            .font(.caption.weight(.semibold))

            if !fin.hasStatements {
                Text("此標的屬 REIT 或特殊架構，暫無標準 IFRS 三表，建議核對港交所官方年度業績之可分派收入（DPU）。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if fin.isFinancial {
                Text("金融機構不適用淨現金／FCF 口徑。")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.orange)
            } else if !fin.cashflow.isEmpty {
                Chart(fin.cashflow) { row in
                    BarMark(
                        x: .value("期間", row.period),
                        y: .value("FCF", ((row.strictFCF ?? 0) * fxRate(for: fin)) / 100.0)
                    )
                    .foregroundStyle((row.strictFCF ?? 0) >= 0 ? Color.green.gradient : Color.red.gradient)
                }
                .frame(height: 150)
                .padding(.vertical, 4)

                CompactKVRow(
                    label: "最新嚴格淨現金",
                    value: displayMoneyYi(fin.latestStrictNetCash, fin: fin),
                    valueColor: (fin.latestStrictNetCash ?? 0) >= 0 ? .green : .orange
                )
                CompactKVRow(
                    label: "最新年度嚴格 FCF",
                    value: displayMoneyYi(fin.latestAnnualFCF, fin: fin)
                )
            }
        }

        // Compact 5Y 3-statement snapshot
        if fin.hasStatements {
            Section("5 年三表精簡摘要（單位：\(unitSuffix(for: fin))）") {
                ForEach(fin.income.suffix(5).reversed()) { inc in
                    let bal = fin.balance.first { $0.period == inc.period }
                    let cf = fin.cashflow.first { $0.period == inc.period }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(inc.period)
                            .font(.caption.weight(.bold).monospacedDigit())
                        HStack {
                            Text("營收 \(displayMoneyYi(inc.rev, fin: fin))")
                            Spacer()
                            Text("淨利 \(displayMoneyYi(inc.np, fin: fin))")
                        }
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        if !fin.isFinancial {
                            HStack {
                                Text("淨現金 \(displayMoneyYi(bal?.strictNetCash, fin: fin))")
                                Spacer()
                                Text("FCF \(displayMoneyYi(cf?.strictFCF, fin: fin))")
                            }
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }

        // Interactive 3-scenario valuation slider
        if let val = fin.valuation {
            let simPrice = val.scenarioPricePerShare(multiple: scenarioMultiple, earningsScale: scenarioScale, isFinancial: fin.isFinancial)
            let upside: Double? = {
                guard let sp = simPrice, let p = val.priceHKD, p > 0 else { return nil }
                return (sp - p) / p * 100.0
            }()
            Section("三情景估值滑桿（\(val.anchorMetric ?? "3年均值")）") {
                HStack {
                    Text("悲觀 \(val.bearTargetHKD.map { BuybackFormatter.formatPrice($0) } ?? "—")")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.red)
                    Spacer()
                    Text("基準 \(val.baseTargetHKD.map { BuybackFormatter.formatPrice($0) } ?? "—")")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.blue)
                    Spacer()
                    Text("樂觀 \(val.bullTargetHKD.map { BuybackFormatter.formatPrice($0) } ?? "—")")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.green)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("估值倍數")
                            .font(.caption)
                        Spacer()
                        Text(String(format: "%.1fx", scenarioMultiple))
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    Slider(value: $scenarioMultiple, in: 4...28, step: 0.5)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("盈利／FCF 情景")
                            .font(.caption)
                        Spacer()
                        Text(String(format: "%+.0f%%", (scenarioScale - 1.0) * 100.0))
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    Slider(value: $scenarioScale, in: 0.5...1.6, step: 0.05)
                }

                CompactKVRow(
                    label: "試算每股內在價值",
                    value: "\(ProFormat.priceHKD(simPrice))\(upside.map { " (\($0 >= 0 ? "+" : "")\(String(format: "%.1f%%", $0)))" } ?? "")",
                    valueColor: (upside ?? 0) >= 0 ? .green : .red
                )

                Button("重設預設倍數") {
                    scenarioMultiple = val.baseMultiple
                    scenarioScale = 1.0
                }
                .font(.caption.weight(.semibold))
            }
        }
    }
}

private struct BuybackChartPoint: Identifiable {
    let label: String
    let amountM: Double
    let vwap: Double?
    var id: String { label }
}
