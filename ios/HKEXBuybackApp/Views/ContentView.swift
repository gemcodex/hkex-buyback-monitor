import SwiftUI
import UIKit

@MainActor
final class BuybackViewModel: ObservableObject {
    @Published var availableDates: [String] = []
    @Published var selectedDateISO: String = ""
    @Published var pickerDate: Date = Date()
    @Published var report: BuybackReportResult?
    @Published var selectedTab: BuybackSortTab = .byAmount
    @Published var selectedCurrency: String = "ALL"
    @Published var searchText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var liveQuotes: [String: LiveStockQuote] = [:]

    private static let hktFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Asia/Hong_Kong")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    func buybackMcapRatio(for rec: BuybackRecord) -> Double? {
        guard let q = liveQuotes[rec.code],
              let mcapYi = q.totalMktCapYi, mcapYi > 0,
              let agg = rec.aggregatePrice else { return nil }
        let fxToHkd: [String: Double] = ["HKD": 1.0, "RMB": 1.09, "CNY": 1.09, "USD": 7.78, "GBP": 9.85, "EUR": 8.35]
        let mcapHkd = (mcapYi * 100_000_000.0) * (fxToHkd[q.currency.uppercased()] ?? 1.0)
        let aggHkd = agg * (fxToHkd[rec.currency.uppercased()] ?? 1.0)
        guard mcapHkd > 0 else { return nil }
        return aggHkd / mcapHkd
    }

    var filteredRecords: [BuybackRecord] {
        guard let report else { return [] }
        let base: [BuybackRecord]
        switch selectedTab {
        case .byAmount: base = report.sortedByAmount
        case .byMcapPct:
            base = report.targetRecords.sorted { a, b in
                let ra = buybackMcapRatio(for: a)
                let rb = buybackMcapRatio(for: b)
                switch (ra, rb) {
                case let (x?, y?): return x != y ? x > y : a.code < b.code
                case (_?, nil): return true
                case (nil, _?): return false
                case (nil, nil): return a.code < b.code
                }
            }
        case .byPct: base = report.sortedByPct
        case .officialOrder: base = report.targetRecords
        }

        return base.filter { rec in
            if selectedCurrency != "ALL" && rec.currency != selectedCurrency {
                return false
            }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !q.isEmpty else { return true }
            let strippedQ = q.drop(while: { $0 == "0" })
            let strippedCode = rec.code.drop(while: { $0 == "0" })
            return rec.code.contains(q)
                || (!strippedQ.isEmpty && strippedCode.contains(strippedQ))
                || rec.nameZh.lowercased().contains(q)
                || rec.companyEn.lowercased().contains(q)
        }
    }

    var availableCurrencies: [String] {
        guard let report else { return ["ALL", "HKD", "RMB"] }
        return ["ALL"] + report.currencyTotals.map(\.currency)
    }

    func initialLoad() async {
        async let datesTask = HKEXService.shared.findAvailablePublishDates(limit: 10)
        await loadReport(publishDate: nil, forceRefresh: false)
        let dates = await datesTask
        if !dates.isEmpty {
            availableDates = dates
        } else if !selectedDateISO.isEmpty {
            availableDates = [selectedDateISO]
        }
    }

    func refreshQuotes() async {
        guard let report else { return }
        let codes = report.targetRecords.map(\.code)
        let fetched = await HKEXService.shared.fetchLiveQuotes(codes: codes)
        if !fetched.isEmpty {
            liveQuotes.merge(fetched) { _, new in new }
        }
    }

    func loadReport(publishDate: String?, forceRefresh: Bool = false) async {
        isLoading = true
        errorMessage = nil
        do {
            let result = try await HKEXService.shared.fetchReport(publishDate: publishDate, forceRefresh: forceRefresh)
            report = result
            selectedDateISO = result.publishDate
            if let d = Self.hktFormatter.date(from: result.publishDate) {
                pickerDate = d
            }
            if !availableDates.contains(result.publishDate) {
                availableDates = ([result.publishDate] + availableDates).sorted(by: >)
            }
            if !availableCurrencies.contains(selectedCurrency) {
                selectedCurrency = "ALL"
            }
            Task { await refreshQuotes() }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loadSelectedPickerDate() async {
        let iso = Self.hktFormatter.string(from: pickerDate)
        await loadReport(publishDate: iso, forceRefresh: false)
    }
}

/// Root 5-tab native SwiftUI shell for HKEX Buyback Monitor Pro.
struct ContentView: View {
    @State private var selectedRootTab: Int = 0

    var body: some View {
        TabView(selection: $selectedRootTab) {
            TodayBuybackView(onSwitchTab: { selectedRootTab = $0 })
                .tabItem {
                    Label("今日回購", systemImage: "chart.bar.doc.horizontal.fill")
                }
                .tag(0)

            SignalComparisonView()
                .tabItem {
                    Label("異動對比", systemImage: "arrow.left.arrow.right.circle.fill")
                }
                .tag(1)

            ScreenerView()
                .tabItem {
                    Label("篩選搜尋", systemImage: "slider.horizontal.3")
                }
                .tag(2)

            FinancialValuationView()
                .tabItem {
                    Label("財務估值", systemImage: "building.columns.fill")
                }
                .tag(3)

            AccountSettingsView()
                .tabItem {
                    Label("Pro 帳戶", systemImage: "crown.fill")
                }
                .tag(4)
        }
    }
}

struct TodayBuybackView: View {
    var onSwitchTab: ((Int) -> Void)? = nil

    @EnvironmentObject private var proDB: ProDatabaseService
    @EnvironmentObject private var subscription: SubscriptionManager
    @StateObject private var vm = BuybackViewModel()
    @State private var selectedRecord: BuybackRecord?
    @State private var showingQA = false
    @State private var showingDatePicker = false
    @State private var shareFileItem: ShareFileItem?
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    proSyncBanner
                    dateHeaderCard

                    if let report = vm.report {
                        summaryGrid(report: report)
                        controlsSection
                        recordsListSection
                    } else if vm.isLoading {
                        ProgressView("正在連線港交所官方伺服器下載並翻譯回購 Excel…")
                            .padding(.vertical, 48)
                    } else if let err = vm.errorMessage {
                        errorCard(err)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 92)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("港股回購監察")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if vm.report != nil {
                        Button("核對") { showingQA = true }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await vm.loadReport(publishDate: vm.selectedDateISO.isEmpty ? nil : vm.selectedDateISO, forceRefresh: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(vm.isLoading)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let report = vm.report {
                    exportBottomBar(report: report)
                }
            }
            .sheet(item: $selectedRecord) { rec in
                BuybackDetailSheet(
                    record: rec,
                    quote: vm.liveQuotes[rec.code],
                    buybackMcapRatio: vm.buybackMcapRatio(for: rec)
                )
            }
            .sheet(isPresented: $showingQA) {
                if let report = vm.report {
                    QASummarySheet(report: report)
                }
            }
            .sheet(isPresented: $showingDatePicker) {
                datePickerSheet
            }
            .sheet(item: $shareFileItem) { item in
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
                if vm.report == nil {
                    await vm.initialLoad()
                }
            }
        }
    }

    // MARK: - Subviews

    private var proSyncBanner: some View {
        Button {
            onSwitchTab?(1)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: subscription.isProUnlocked ? "externaldrive.fill.badge.checkmark" : "crown.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(subscription.isProUnlocked ? .green : .orange)

                VStack(alignment: .leading, spacing: 1) {
                    Text(proDB.totalRecordsCount > 0
                         ? "2024–至今歷史庫：\(BuybackFormatter.formatInt(proDB.totalRecordsCount)) 筆（\(BuybackFormatter.formatInt(proDB.totalCompaniesCount)) 隻）"
                         : "2024–至今全量回購與估值資料庫")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(proDB.isSyncing
                         ? "正在背景同步最新交易日…"
                         : "最後更新：\(proDB.lastUpdatedHKT) · 點按查看異動對比")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var dateHeaderCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if let report = vm.report {
                    Text("登載日 \(report.publishDate) · 交易日 \(report.targetTradingDate)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("HKEX 主板官方回購報告")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    showingDatePicker = true
                } label: {
                    Label("自選日期", systemImage: "calendar")
                        .font(.caption.weight(.semibold))
                }
            }

            if !vm.availableDates.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(vm.availableDates, id: \.self) { dateStr in
                            let isSelected = dateStr == vm.selectedDateISO
                            Button {
                                if !isSelected {
                                    Task { await vm.loadReport(publishDate: dateStr) }
                                }
                            } label: {
                                Text(String(dateStr.dropFirst(5)))
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(isSelected ? Color("AccentColor") : Color(.tertiarySystemGroupedBackground))
                                    .foregroundColor(isSelected ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            }
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func summaryGrid(report: BuybackReportResult) -> some View {
        let hkd = report.currencySummary(for: "HKD")
        let rmb = report.currencySummary(for: "RMB")
        let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

        return LazyVGrid(columns: columns, spacing: 8) {
            statCard(
                title: "港元回購總額",
                badge: "\(hkd?.count ?? 0) 筆",
                value: BuybackFormatter.compactMoney(hkd?.totalAmount ?? 0, currency: "HKD"),
                subtitle: "\(BuybackFormatter.formatInt(hkd?.totalShares ?? 0)) 股"
            )
            statCard(
                title: "人民幣回購總額",
                badge: "\(rmb?.count ?? 0) 筆",
                value: BuybackFormatter.compactMoney(rmb?.totalAmount ?? 0, currency: "RMB"),
                subtitle: "\(BuybackFormatter.formatInt(rmb?.totalShares ?? 0)) 股"
            )
            statCard(
                title: "目標交易日紀錄",
                badge: String(report.targetTradingDate.dropFirst(5)),
                value: "\(report.targetRecords.count) 筆",
                subtitle: "唯一股號 \(report.targetUniqueCodes) 隻"
            )
            Button {
                showingQA = true
            } label: {
                statCard(
                    title: "官方核對與補報",
                    badge: report.qa.hasAnyNotice ? "留意" : "通過",
                    value: report.qa.vwapExceptionCount > 0 ? "QA 例外 \(report.qa.vwapExceptionCount) 筆" : "全部核對通過",
                    subtitle: "補報 \(report.lateRecords.count) 筆 · 點按詳情",
                    badgeColor: report.qa.hasAnyNotice ? .orange : .green
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func statCard(
        title: String,
        badge: String,
        value: String,
        subtitle: String,
        badgeColor: Color = .secondary
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(badge)
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundColor(badgeColor)
            }
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var controlsSection: some View {
        VStack(spacing: 8) {
            Picker("排序方式", selection: $vm.selectedTab) {
                ForEach(BuybackSortTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜尋五位股號或中英文名稱", text: $vm.searchText)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                if !vm.searchText.isEmpty {
                    Button {
                        vm.searchText = ""
                    } label: {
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
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(vm.availableCurrencies, id: \.self) { curr in
                            let active = vm.selectedCurrency == curr
                            Button {
                                vm.selectedCurrency = curr
                            } label: {
                                Text(curr == "ALL" ? "全部" : "\(curr) \(BuybackFormatter.currencyUnitZh(curr))")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(active ? Color("AccentColor") : Color(.secondarySystemGroupedBackground))
                                    .foregroundColor(active ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                Spacer()
                Text("\(vm.filteredRecords.count) 筆")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var recordsListSection: some View {
        LazyVStack(spacing: 8) {
            if vm.isLoading {
                ProgressView("正在更新資料…")
                    .padding(.vertical, 24)
            } else if vm.filteredRecords.isEmpty {
                Text("找不到符合條件的回購紀錄。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 32)
            } else {
                ForEach(vm.filteredRecords) { record in
                    BuybackRowView(
                        record: record,
                        quote: vm.liveQuotes[record.code],
                        buybackMcapRatio: vm.buybackMcapRatio(for: record)
                    )
                    .onTapGesture {
                        selectedRecord = record
                    }
                }
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(.orange)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("重新載入最新報告") {
                Task { await vm.loadReport(publishDate: nil, forceRefresh: true) }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func exportBottomBar(report: BuybackReportResult) -> some View {
        HStack(spacing: 8) {
            Button {
                do {
                    let url = try XLSXExporter.exportToTemporaryFile(report: report)
                    shareFileItem = ShareFileItem(url: url)
                } catch {
                    exportError = error.localizedDescription
                }
            } label: {
                Label("匯出中文 Excel（3 分頁・含排序）", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private var datePickerSheet: some View {
        NavigationStack {
            VStack {
                DatePicker(
                    "選擇港交所登載日",
                    selection: $vm.pickerDate,
                    in: ...Date(),
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .environment(\.locale, Locale(identifier: "zh_Hant_HK"))
                .padding()
                Spacer()
            }
            .navigationTitle("選擇登載日")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showingDatePicker = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("查詢") {
                        showingDatePicker = false
                        Task { await vm.loadSelectedPickerDate() }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ShareFileItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
