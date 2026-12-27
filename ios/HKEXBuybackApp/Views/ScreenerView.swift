import SwiftUI

struct ScreenerView: View {
    @EnvironmentObject private var proDB: ProDatabaseService
    @EnvironmentObject private var subscription: SubscriptionManager

    @State private var searchText: String = ""
    @State private var selectedWindow: ScreenerWindow = .all2024
    @State private var selectedPreset: ScreenerPreset = .none
    @State private var sortOption: ScreenerSortOption = .amountDesc
    @State private var excludeRedLines: Bool = false
    @State private var positiveFCFOnly: Bool = false
    @State private var cancelOnly: Bool = false
    @State private var minAmountYi: Double = 0.0
    @State private var minTotalYieldPct: Double = 0.0
    @State private var showingFilters: Bool = false
    @State private var selectedCode: CodeSheetItem?
    @State private var showingPaywall = false
    @State private var shareItem: ShareFileItem?
    @State private var exportError: String?

    private func discountPct(for c: CompanySummary) -> Double? {
        guard let vwap = c.vwapAllHKD, vwap > 0,
              let price = proDB.financialsByCode[c.code]?.valuation?.priceHKD, price > 0 else { return nil }
        return (price - vwap) / vwap * 100.0
    }

    private var filteredCompanies: [CompanySummary] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let stripped = q.drop(while: { $0 == "0" })

        var items = proDB.companies.filter { c in
            // Window filter (must have activity in selected window unless searching directly)
            if q.isEmpty && c.amount(for: selectedWindow) <= 0 && selectedPreset != .near10PctCap {
                return false
            }

            if !q.isEmpty {
                let match = c.code.contains(q)
                    || (!stripped.isEmpty && c.code.drop(while: { $0 == "0" }).contains(stripped))
                    || c.nameZh.lowercased().contains(q)
                    || c.companyEn.lowercased().contains(q)
                if !match { return false }
            }

            let fin = proDB.financialsByCode[c.code]
            let val = fin?.valuation

            // Preset chips
            switch selectedPreset {
            case .none:
                break
            case .discountToVWAP:
                guard let disc = discountPct(for: c), disc <= -5.0 else { return false }
            case .totalYield8:
                guard let y = val?.totalYieldAftertax, y >= 8.0 else { return false }
            case .netCashPosFCF:
                guard let fin, !fin.isFinancial,
                      let nc = fin.latestStrictNetCash, nc > 0,
                      let fcf = fin.latestAnnualFCF, fcf > 0 else { return false }
            case .near10PctCap:
                guard let cum = c.latestCumPct, cum >= 0.06 else { return false }
            }

            // Advanced filters
            if excludeRedLines, let fin, !fin.redLines.isEmpty { return false }
            if positiveFCFOnly {
                guard let fin, !fin.isFinancial, let fcf = fin.latestAnnualFCF, fcf > 0 else { return false }
            }
            if cancelOnly && !c.isMostlyCancelled { return false }
            if minAmountYi > 0 && c.amount(for: selectedWindow) < minAmountYi * 100_000_000.0 { return false }
            if minTotalYieldPct > 0 {
                guard let y = val?.totalYieldAftertax, y >= minTotalYieldPct else { return false }
            }

            return true
        }

        // Sorting
        items.sort { a, b in
            switch sortOption {
            case .amountDesc:
                return a.amount(for: selectedWindow) > b.amount(for: selectedWindow)
            case .totalYieldDesc:
                let ya = proDB.financialsByCode[a.code]?.valuation?.totalYieldAftertax ?? -999
                let yb = proDB.financialsByCode[b.code]?.valuation?.totalYieldAftertax ?? -999
                return ya > yb
            case .discountDesc:
                let da = discountPct(for: a) ?? 999
                let db = discountPct(for: b) ?? 999
                return da < db
            case .cumPctDesc:
                return (a.latestCumPct ?? -1) > (b.latestCumPct ?? -1)
            case .streakDesc:
                return a.activeStreak > b.activeStreak
            }
        }
        return items
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 11) {
                    if !subscription.isProUnlocked {
                        ProLockedBanner(
                            title: "解鎖機構級多維回購篩選器",
                            subtitle: "結合 2024–至今歷史回購金額、均價折讓、嚴格淨現金、FCF 及稅後總回報率快速選股，支援一鍵匯出 CSV。",
                            onUpgrade: { showingPaywall = true }
                        )
                    }

                    searchAndSortRow
                    windowPicker
                    presetChipsRow
                    activeFilterSummaryBar

                    if filteredCompanies.isEmpty {
                        ContentUnavailableView(
                            "未找到符合條件的股份",
                            systemImage: "magnifyingglass",
                            description: Text("請嘗試放寬篩選條件、切換時間窗口或清空關鍵字。")
                        )
                        .padding(.vertical, 28)
                    } else {
                        LazyVStack(spacing: 8) {
                            let displayed = subscription.isProUnlocked ? filteredCompanies : Array(filteredCompanies.prefix(8))
                            ForEach(displayed) { company in
                                companyCard(company)
                                    .onTapGesture {
                                        selectedCode = CodeSheetItem(code: company.code)
                                    }
                            }
                            if !subscription.isProUnlocked && filteredCompanies.count > 8 {
                                Text("免費版顯示前 8 隻股份；升級 Pro 解鎖全部 \(filteredCompanies.count) 隻結果與 CSV 匯出。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.vertical, 10)
                            }
                        }
                    }

                    DisclaimerFooterCard(compact: true)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("篩選搜尋")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingFilters = true
                    } label: {
                        Label("條件", systemImage: hasCustomFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if subscription.isProUnlocked {
                            exportCSV()
                        } else {
                            showingPaywall = true
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(filteredCompanies.isEmpty)
                }
            }
            .sheet(isPresented: $showingFilters) {
                filtersSheet
            }
            .sheet(item: $selectedCode) { item in
                BuybackDetailSheet(code: item.code)
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallSheet()
            }
            .sheet(item: $shareItem) { item in
                ActivityShareSheet(activityItems: [item.url])
            }
            .alert("匯出失敗", isPresented: Binding(
                get: { exportError != nil },
                set: { if !$0 { exportError = nil } }
            )) {
                Button("確定", role: .cancel) {}
            } message: {
                Text(exportError ?? "")
            }
            .task {
                if proDB.companies.isEmpty {
                    await proDB.initialLoad()
                }
            }
        }
    }

    private var hasCustomFilters: Bool {
        excludeRedLines || positiveFCFOnly || cancelOnly || minAmountYi > 0 || minTotalYieldPct > 0
    }

    private var searchAndSortRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("股號／繁中／英文名稱", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

            HStack {
                Text("排序")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Picker("排序", selection: $sortOption) {
                    ForEach(ScreenerSortOption.allCases) { opt in
                        Text(opt.rawValue).tag(opt)
                    }
                }
                .pickerStyle(.menu)
                Spacer()
                Text("共 \(filteredCompanies.count) 隻")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var windowPicker: some View {
        Picker("時間窗口", selection: $selectedWindow) {
            ForEach(ScreenerWindow.allCases) { win in
                Text(win.rawValue).tag(win)
            }
        }
        .pickerStyle(.segmented)
    }

    private var presetChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(ScreenerPreset.allCases) { preset in
                    let active = selectedPreset == preset
                    Button {
                        if preset != .none && !subscription.isProUnlocked {
                            showingPaywall = true
                        } else {
                            selectedPreset = preset
                        }
                    } label: {
                        Text(preset.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(active ? Color("AccentColor") : Color(.secondarySystemGroupedBackground))
                            .foregroundColor(active ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var activeFilterSummaryBar: some View {
        Group {
            if hasCustomFilters {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        if excludeRedLines { TagPill(text: "已排除紅線", color: .red) }
                        if positiveFCFOnly { TagPill(text: "僅正 FCF", color: .green) }
                        if cancelOnly { TagPill(text: "僅擬註銷為主", color: .blue) }
                        if minAmountYi > 0 { TagPill(text: "金額 ≥ \(String(format: "%.1f", minAmountYi)) 億港元", color: .orange) }
                        if minTotalYieldPct > 0 { TagPill(text: "稅後總回報 ≥ \(String(format: "%.1f%%", minTotalYieldPct))", color: .purple) }
                        Button("清除") {
                            excludeRedLines = false
                            positiveFCFOnly = false
                            cancelOnly = false
                            minAmountYi = 0
                            minTotalYieldPct = 0
                        }
                        .font(.caption2.weight(.semibold))
                    }
                }
            }
        }
    }

    private func companyCard(_ company: CompanySummary) -> some View {
        let fin = proDB.financialsByCode[company.code]
        let val = fin?.valuation
        let disc = discountPct(for: company)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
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
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                    }
                    HStack(spacing: 5) {
                        TagPill(text: "\(company.days(for: selectedWindow)) 日", color: .secondary)
                        if company.activeStreak >= 2 {
                            TagPill(text: "連買 \(company.activeStreak) 日", color: .blue)
                        }
                        if company.isMostlyCancelled {
                            TagPill(text: "擬註銷", color: .green)
                        }
                        if let red = fin?.redLines.first {
                            RedLineChip(label: red)
                        }
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(ProFormat.moneyHKD(company.amount(for: selectedWindow)))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                    Text("累計 \(ProFormat.ratioPct(company.latestCumPct, decimals: 2))")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundColor(.orange)
                }
            }

            HStack(spacing: 0) {
                miniStat("現價", val?.priceHKD.map { BuybackFormatter.formatPrice($0) + " 港元" } ?? "—")
                Spacer()
                miniStat("全期均價", company.vwapAllHKD.map { BuybackFormatter.formatPrice($0) } ?? "—")
                Spacer()
                miniStat(
                    "較均價",
                    disc.map { ProFormat.pct($0, decimals: 1, showSign: true) } ?? "—",
                    color: (disc ?? 0) <= 0 ? .green : .secondary
                )
                Spacer()
                miniStat(
                    "稅後總回報",
                    ProFormat.pct(val?.totalYieldAftertax, decimals: 1),
                    color: (val?.totalYieldAftertax ?? 0) >= 8 ? .orange : .primary,
                    align: .trailing
                )
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func miniStat(_ label: String, _ value: String, color: Color = .primary, align: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: align, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundColor(color)
        }
    }

    private var filtersSheet: some View {
        NavigationStack {
            Form {
                Section("基本面與紅線篩選") {
                    Toggle("排除紅線警示公司", isOn: $excludeRedLines)
                    Toggle("僅顯示正嚴格自由現金流（FCF > 0）", isOn: $positiveFCFOnly)
                    Toggle("僅顯示擬註銷為主（>= 50%）", isOn: $cancelOnly)
                }
                Section("門檻設定") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("窗口最低回購金額")
                            Spacer()
                            Text("\(String(format: "%.1f", minAmountYi)) 億港元")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $minAmountYi, in: 0...50, step: 0.5)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("最低稅後總回報率（息+回購）")
                            Spacer()
                            Text("\(String(format: "%.1f%%", minTotalYieldPct))")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $minTotalYieldPct, in: 0...20, step: 0.5)
                    }
                }
                Section {
                    Button("重設所有篩選條件", role: .destructive) {
                        selectedPreset = .none
                        excludeRedLines = false
                        positiveFCFOnly = false
                        cancelOnly = false
                        minAmountYi = 0
                        minTotalYieldPct = 0
                    }
                }
            }
            .navigationTitle("進階篩選條件")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showingFilters = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func exportCSV() {
        do {
            let url = try proDB.exportScreenerCSV(items: filteredCompanies, window: selectedWindow)
            shareItem = ShareFileItem(url: url)
        } catch {
            exportError = error.localizedDescription
        }
    }
}
