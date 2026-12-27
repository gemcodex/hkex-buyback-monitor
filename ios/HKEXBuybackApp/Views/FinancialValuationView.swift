import Charts
import SwiftUI

struct FinancialValuationView: View {
    @EnvironmentObject private var proDB: ProDatabaseService
    @EnvironmentObject private var subscription: SubscriptionManager

    @State private var searchText: String = ""
    @State private var selectedTab: StatementTab = .valuation
    @State private var selectedCode: String = "00700"
    @State private var scenarioMultiple: Double = 12.0
    @State private var scenarioScale: Double = 1.0
    @State private var showingDetailSheet: CodeSheetItem?
    @State private var showingPaywall = false

    enum StatementTab: String, CaseIterable, Identifiable {
        case valuation = "估值情景"
        case income = "損益表"
        case balance = "資產負債"
        case cashflow = "現金流"

        var id: String { rawValue }
    }

    private var sortedFinancials: [CompanyFinancials] {
        let all = Array(proDB.financialsByCode.values)
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let stripped = q.drop(while: { $0 == "0" })

        let filtered = q.isEmpty ? all : all.filter { f in
            f.code.contains(q)
                || (!stripped.isEmpty && f.code.drop(while: { $0 == "0" }).contains(stripped))
                || f.nameZh.lowercased().contains(q)
        }

        return filtered.sorted { a, b in
            let aa = proDB.companiesByCode[a.code]?.amountAllHKD ?? 0
            let ab = proDB.companiesByCode[b.code]?.amountAllHKD ?? 0
            if aa != ab { return aa > ab }
            return a.code < b.code
        }
    }

    private var activeCompany: CompanyFinancials? {
        proDB.financialsByCode[selectedCode] ?? sortedFinancials.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if !subscription.isProUnlocked {
                        ProLockedBanner(
                            title: "解鎖 5 年三表 IFRS 財務與估值引擎",
                            subtitle: "檢視嚴格淨現金、嚴格自由現金流（FCF）、香港直接持有稅後總回報率，並以互動滑桿壓力測試悲觀／基準／樂觀估值。",
                            onUpgrade: { showingPaywall = true }
                        )
                    }

                    searchAndPickerCard

                    if let company = activeCompany {
                        if subscription.isProUnlocked || company.code == "00700" || company.code == "00883" {
                            companyHeaderCard(company)
                            Picker("報表分頁", selection: $selectedTab) {
                                ForEach(StatementTab.allCases) { tab in
                                    Text(tab.rawValue).tag(tab)
                                }
                            }
                            .pickerStyle(.segmented)

                            switch selectedTab {
                            case .valuation:
                                valuationSection(company)
                            case .income:
                                incomeSection(company)
                            case .balance:
                                balanceSection(company)
                            case .cashflow:
                                cashflowSection(company)
                            }
                        } else {
                            ProLockedBanner(
                                title: "\(company.code) \(company.nameZh) 財務模型",
                                subtitle: "免費版僅開放騰訊（00700）及中海油（00883）示範；升級 Pro 即可檢視全部港股 5 年財報。",
                                onUpgrade: { showingPaywall = true }
                            )
                        }
                    } else if proDB.isSyncing {
                        ProgressView("正在下載 5 年財務估值資料…")
                            .padding(.vertical, 36)
                    } else {
                        ContentUnavailableView(
                            "暫無財報數據",
                            systemImage: "building.columns",
                            description: Text("請先於「Pro 帳戶」手動同步離線資料庫，或檢查網絡連線。")
                        )
                        .padding(.vertical, 28)
                    }

                    DisclaimerFooterCard(compact: false)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("財務估值")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let c = activeCompany {
                        Button("詳情") {
                            showingDetailSheet = CodeSheetItem(code: c.code)
                        }
                    }
                }
            }
            .sheet(item: $showingDetailSheet) { item in
                BuybackDetailSheet(code: item.code)
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallSheet()
            }
            .task {
                if proDB.financialsByCode.isEmpty {
                    await proDB.initialLoad()
                }
                if proDB.financialsByCode[selectedCode] == nil, let first = sortedFinancials.first {
                    selectedCode = first.code
                    resetSliders(for: first)
                }
            }
            .onChange(of: selectedCode) { _, _ in
                if let c = proDB.financialsByCode[selectedCode] {
                    resetSliders(for: c)
                }
            }
        }
    }

    private func resetSliders(for company: CompanyFinancials) {
        scenarioMultiple = company.valuation?.baseMultiple ?? 12.0
        scenarioScale = 1.0
    }

    private var searchAndPickerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜尋股號或繁中名稱（例：00883／中海油）", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(Array(sortedFinancials.prefix(18))) { f in
                        let active = activeCompany?.code == f.code
                        Button {
                            selectedCode = f.code
                        } label: {
                            Text("\(f.code) \(f.nameZh)")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(active ? Color("AccentColor") : Color(.tertiarySystemGroupedBackground))
                                .foregroundColor(active ? .white : .primary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func companyHeaderCard(_ company: CompanyFinancials) -> some View {
        let val = company.valuation
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(company.code)
                            .font(.caption.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color("AccentColor").opacity(0.14))
                            .foregroundColor(Color("AccentColor"))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        Text(company.nameZh)
                            .font(.headline)
                    }
                    HStack(spacing: 5) {
                        TagPill(text: company.orgType, color: .blue)
                        TagPill(text: "財報幣種 \(company.tableCurrency)", color: .secondary)
                        TagPill(text: "\(company.secTypeZh) 股息稅 \(Int((company.divTaxRate * 100).rounded()))%", color: .indigo)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(ProFormat.priceHKD(val?.priceHKD))
                        .font(.headline.weight(.bold).monospacedDigit())
                    if let chg = val?.changePct {
                        Text(ProFormat.pct(chg, decimals: 2, showSign: true))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundColor(chg >= 0 ? .green : .red)
                    }
                }
            }

            if !company.redLines.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(company.redLines, id: \.self) { r in
                            RedLineChip(label: r)
                        }
                    }
                }
            } else {
                Label("未觸發 4 大財務紅線", systemImage: "checkmark.shield.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.green)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func valuationSection(_ company: CompanyFinancials) -> some View {
        let val = company.valuation
        let simulatedPrice = val?.scenarioPricePerShare(
            multiple: scenarioMultiple,
            earningsScale: scenarioScale,
            isFinancial: company.isFinancial
        )
        let upsidePct: Double? = {
            guard let sp = simulatedPrice, let p = val?.priceHKD, p > 0 else { return nil }
            return (sp - p) / p * 100.0
        }()

        return VStack(spacing: 10) {
            VStack(spacing: 8) {
                HStack {
                    Text("核心估值與稅後股東回報")
                        .font(.subheadline.weight(.bold))
                    Spacer()
                }
                CompactKVRow(label: "A+H 總市值（港元）", value: ProFormat.moneyHKD(val?.ahMcapHKD))
                CompactKVRow(label: "PE (TTM) / PB", value: "\(ProFormat.multiple(val?.peTTM)) / \(ProFormat.multiple(val?.pb))")
                CompactKVRow(label: "嚴格 FCF 收益率", value: company.isFinancial ? "金融機構不適用" : ProFormat.pct(val?.fcfYieldPct))
                CompactKVRow(label: "嚴格淨現金佔市值", value: company.isFinancial ? "金融機構不適用" : ProFormat.pct(val?.netCashMcapPct))
                Divider()
                CompactKVRow(label: "稅前股息率", value: ProFormat.pct(val?.divYieldPretax))
                CompactKVRow(label: "稅後股息率（香港口徑）", value: ProFormat.pct(val?.divYieldAftertax))
                CompactKVRow(label: "TTM 回購收益率", value: ProFormat.pct(val?.buybackYieldTTM))
                CompactKVRow(
                    label: "稅後總回報率（息＋回購）",
                    value: ProFormat.pct(val?.totalYieldAftertax),
                    valueColor: (val?.totalYieldAftertax ?? 0) >= 8 ? .orange : .primary
                )
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 10) {
                Text("互動情景壓力測試（\(val?.anchorMetric ?? "3年均値")）")
                    .font(.subheadline.weight(.bold))

                HStack {
                    scenarioBox("悲觀", val?.bearTargetHKD, val?.priceHKD, color: .red)
                    scenarioBox("基準", val?.baseTargetHKD, val?.priceHKD, color: .blue)
                    scenarioBox("樂觀", val?.bullTargetHKD, val?.priceHKD, color: .green)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("目標倍數")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.1fx", scenarioMultiple))
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    Slider(value: $scenarioMultiple, in: 4...28, step: 0.5)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("盈利／FCF 調整幅度")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%+.0f%%", (scenarioScale - 1.0) * 100.0))
                            .font(.caption.weight(.bold).monospacedDigit())
                    }
                    Slider(value: $scenarioScale, in: 0.5...1.6, step: 0.05)
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("試算每股內在價值")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(ProFormat.priceHKD(simulatedPrice))
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundColor(Color("AccentColor"))
                    }
                    Spacer()
                    if let up = upsidePct {
                        Text("較現價 \(ProFormat.pct(up, decimals: 1, showSign: true))")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundColor(up >= 0 ? .green : .red)
                    }
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func scenarioBox(_ title: String, _ target: Double?, _ current: Double?, color: Color) -> some View {
        let up: Double? = {
            guard let t = target, let c = current, c > 0 else { return nil }
            return (t - c) / c * 100.0
        }()
        return VStack(spacing: 3) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundColor(color)
            Text(target.map { BuybackFormatter.formatPrice($0) + " 港元" } ?? "—")
                .font(.caption.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(up.map { ProFormat.pct($0, decimals: 0, showSign: true) } ?? "—")
                .font(.caption2.monospacedDigit())
                .foregroundColor((up ?? 0) >= 0 ? .green : .red)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func incomeSection(_ company: CompanyFinancials) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("5 年損益表（單位：百萬\(BuybackFormatter.currencyUnitZh(company.tableCurrency))）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            if !company.income.isEmpty {
                Chart(company.income) { row in
                    BarMark(
                        x: .value("期間", row.period),
                        y: .value("股東應占溢利", row.np ?? 0)
                    )
                    .foregroundStyle(Color("AccentColor").gradient)
                }
                .frame(height: 170)
            }

            ForEach(company.income.reversed()) { row in
                VStack(spacing: 4) {
                    HStack {
                        Text(row.period)
                            .font(.subheadline.weight(.bold).monospacedDigit())
                        Spacer()
                        if let eps = row.eps {
                            Text("EPS \(String(format: "%.2f", eps))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    CompactKVRow(label: "營業收入", value: ProFormat.moneyMillions(row.rev, currency: company.tableCurrency))
                    CompactKVRow(label: "經營溢利", value: ProFormat.moneyMillions(row.op, currency: company.tableCurrency))
                    CompactKVRow(label: "股東應占溢利", value: ProFormat.moneyMillions(row.np, currency: company.tableCurrency))
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func balanceSection(_ company: CompanyFinancials) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("資產負債與嚴格淨現金（百萬\(BuybackFormatter.currencyUnitZh(company.tableCurrency))）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            if company.isFinancial {
                Text("金融機構不適用淨現金／FCF 口徑。")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.orange)
                    .padding(.vertical, 6)
            }

            ForEach(company.balance.reversed()) { row in
                VStack(spacing: 4) {
                    HStack {
                        Text(row.period)
                            .font(.subheadline.weight(.bold).monospacedDigit())
                        Spacer()
                        if !company.isFinancial {
                            Text("淨現金 \(ProFormat.moneyMillions(row.strictNetCash, currency: company.tableCurrency))")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundColor((row.strictNetCash ?? 0) >= 0 ? .green : .orange)
                        }
                    }
                    CompactKVRow(label: "自由現金＋短期存款", value: ProFormat.moneyMillions(row.cash, currency: company.tableCurrency))
                    CompactKVRow(label: "受限制現金（不計淨現金）", value: ProFormat.moneyMillions(row.restrictedCash, currency: company.tableCurrency))
                    CompactKVRow(
                        label: "有息負債＋租賃負債",
                        value: ProFormat.moneyMillions((row.stDebt ?? 0) + (row.ltDebt ?? 0) + (row.leaseDebt ?? 0), currency: company.tableCurrency)
                    )
                    CompactKVRow(label: "少數股東權益／總權益", value: "\(ProFormat.moneyMillions(row.mi, currency: company.tableCurrency)) / \(ProFormat.moneyMillions(row.totalEquity, currency: company.tableCurrency))")
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func cashflowSection(_ company: CompanyFinancials) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("現金流量與嚴格 FCF（百萬\(BuybackFormatter.currencyUnitZh(company.tableCurrency))）")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            if company.isFinancial {
                Text("金融機構不適用淨現金／FCF 口徑。")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.orange)
            } else if !company.cashflow.isEmpty {
                Chart(company.cashflow) { row in
                    BarMark(
                        x: .value("期間", row.period),
                        y: .value("嚴格 FCF", row.strictFCF ?? 0)
                    )
                    .foregroundStyle((row.strictFCF ?? 0) >= 0 ? Color.green.gradient : Color.red.gradient)
                }
                .frame(height: 170)
            }

            ForEach(company.cashflow.reversed()) { row in
                VStack(spacing: 4) {
                    HStack {
                        Text(row.period)
                            .font(.subheadline.weight(.bold).monospacedDigit())
                        Spacer()
                        if !company.isFinancial {
                            Text("FCF \(ProFormat.moneyMillions(row.strictFCF, currency: company.tableCurrency))")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundColor((row.strictFCF ?? 0) >= 0 ? .green : .red)
                        }
                    }
                    CompactKVRow(label: "經營現金流（CFO）", value: ProFormat.moneyMillions(row.cfo, currency: company.tableCurrency))
                    CompactKVRow(label: "現金資本開支（Capex）", value: ProFormat.moneyMillions(row.capex, currency: company.tableCurrency))
                    CompactKVRow(label: "已付股息", value: ProFormat.moneyMillions(row.divPaid, currency: company.tableCurrency))
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
