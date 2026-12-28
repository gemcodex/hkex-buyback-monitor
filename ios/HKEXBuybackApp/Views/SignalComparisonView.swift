import SwiftUI

struct SignalComparisonView: View {
    @EnvironmentObject private var proDB: ProDatabaseService
    @EnvironmentObject private var subscription: SubscriptionManager

    @State private var targetDate: String = ""
    @State private var compareDate: String = ""
    @State private var selectedBucket: SignalBucket = .newlyInitiated
    @State private var searchText: String = ""
    @State private var watchlistOnly: Bool = false
    @State private var selectedCode: CodeSheetItem?
    @State private var showingPaywall = false

    private var availableDates: [String] {
        proDB.allTradingDates.reversed()
    }

    private var snapshot: DayChangesSnapshot {
        let effectiveTarget = targetDate.isEmpty ? (availableDates.first ?? "") : targetDate
        let effectiveCompare: String = {
            if !compareDate.isEmpty { return compareDate }
            guard let idx = proDB.allTradingDates.firstIndex(of: effectiveTarget), idx > 0 else { return "" }
            return proDB.allTradingDates[idx - 1]
        }()
        return proDB.computeComparison(targetDate: effectiveTarget, compareDate: effectiveCompare)
    }

    private var filteredEntries: [SignalEntry] {
        let list = snapshot.items(for: selectedBucket)
        return list.filter { e in
            if watchlistOnly && !proDB.isWatched(e.code) { return false }
            return ProSearchNormalizer.matches(
                query: searchText,
                code: e.code,
                nameZh: e.nameZh,
                companyEn: e.companyEn
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if !subscription.isProUnlocked {
                        ProLockedBanner(
                            title: "解鎖雙交易日異動對比引擎",
                            subtitle: "自選 2024-01-02 至今任何兩個交易日，追蹤 5 大非重疊信號分桶（新加入／重啟／持續／單日停手／正式暫停）。",
                            onUpgrade: { showingPaywall = true }
                        )
                    }

                    dateSelectorCard
                    bucketPillsBar

                    if proDB.isLoadingFullHistory {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("正在載入 2024–至今全部年份分片…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }

                    searchBar

                    if filteredEntries.isEmpty {
                        ContentUnavailableView(
                            "暫無符合信號",
                            systemImage: selectedBucket.systemImage,
                            description: Text("目前所選日期對比或搜尋關鍵字下，此分桶並無紀錄。")
                        )
                        .padding(.vertical, 28)
                    } else {
                        LazyVStack(spacing: 8) {
                            let displayed = subscription.isProUnlocked ? filteredEntries : Array(filteredEntries.prefix(3))
                            ForEach(displayed) { entry in
                                signalCard(entry)
                                    .onTapGesture {
                                        selectedCode = CodeSheetItem(code: entry.code)
                                    }
                            }
                            if !subscription.isProUnlocked && filteredEntries.count > 3 {
                                Text("免費版僅顯示前 3 筆，升級 Pro 即可查閱全部 \(filteredEntries.count) 筆。")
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
            .navigationTitle("異動對比")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await proDB.syncAll(force: true)
                            await proDB.ensureAllHistoryShardsLoaded()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(proDB.isSyncing || proDB.isLoadingFullHistory)
                }
            }
            .sheet(item: $selectedCode) { item in
                BuybackDetailSheet(code: item.code)
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallSheet()
            }
            .task {
                if availableDates.isEmpty {
                    await proDB.initialLoad()
                }
                syncDefaultDates()
                await proDB.ensureAllHistoryShardsLoaded()
            }
            .onChange(of: proDB.allTradingDates) { _, _ in
                syncDefaultDates()
            }
        }
    }

    private func syncDefaultDates() {
        let dates = proDB.allTradingDates
        guard !dates.isEmpty else { return }
        if targetDate.isEmpty || !dates.contains(targetDate) {
            targetDate = dates.last!
        }
        if compareDate.isEmpty || !dates.contains(compareDate) {
            if let idx = dates.firstIndex(of: targetDate), idx > 0 {
                compareDate = dates[idx - 1]
            } else {
                compareDate = targetDate
            }
        }
    }

    private var dateSelectorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(snapshot.isCustomComparison ? "自選雙交易日對比（A vs B）" : "雙交易日對比")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                if subscription.isProUnlocked,
                   !targetDate.isEmpty,
                   let idx = proDB.allTradingDates.firstIndex(of: targetDate), idx > 0 {
                    Button("設為上一交易日") {
                        compareDate = proDB.allTradingDates[idx - 1]
                    }
                    .font(.caption2.weight(.semibold))
                } else if !subscription.isProUnlocked {
                    Button {
                        showingPaywall = true
                    } label: {
                        Label("Pro 自選日期", systemImage: "lock.fill")
                            .font(.caption2.weight(.semibold))
                    }
                }
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("目標交易日")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Picker("目標交易日", selection: $targetDate) {
                        ForEach(availableDates, id: \.self) { d in
                            Text(d).tag(d)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Image(systemName: "arrow.left.arrow.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 14)

                VStack(alignment: .leading, spacing: 4) {
                    Text("對比交易日")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Picker("對比交易日", selection: $compareDate) {
                        ForEach(availableDates, id: \.self) { d in
                            Text(d).tag(d)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .disabled(!subscription.isProUnlocked && availableDates.count > 1)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var bucketPillsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(SignalBucket.allCases) { bucket in
                    let active = selectedBucket == bucket
                    let count = snapshot.count(for: bucket)
                    Button {
                        selectedBucket = bucket
                    } label: {
                        HStack(spacing: 5) {
                            Text(bucket.titleZh(isCustom: snapshot.isCustomComparison))
                                .font(.caption.weight(.semibold))
                            Text("\(count)")
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(active ? Color.white.opacity(0.24) : Color.secondary.opacity(0.16))
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(active ? bucketColor(bucket) : Color(.secondarySystemGroupedBackground))
                        .foregroundColor(active ? .white : .primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜尋股號／繁簡中文／英文", text: $searchText)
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

            Button {
                watchlistOnly.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: watchlistOnly ? "star.fill" : "star")
                    Text("自選")
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background(watchlistOnly ? Color.orange : Color(.secondarySystemGroupedBackground))
                .foregroundColor(watchlistOnly ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func signalCard(_ entry: SignalEntry) -> some View {
        let watched = proDB.isWatched(entry.code)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(entry.code)
                            .font(.caption.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color("AccentColor").opacity(0.14))
                            .foregroundColor(Color("AccentColor"))
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        Text(entry.nameZh)
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                        Button {
                            proDB.toggleWatchlist(entry.code)
                        } label: {
                            Image(systemName: watched ? "star.fill" : "star")
                                .font(.caption)
                                .foregroundColor(watched ? .orange : .secondary)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 5) {
                        if entry.isAOnly {
                            TagPill(text: "A股", color: .orange)
                        }
                        if entry.streak >= 2 {
                            TagPill(text: "連買 \(entry.streak) 日", color: .blue)
                        }
                        if entry.isFirstSince2024 {
                            TagPill(text: "2024首購", color: .purple)
                        } else if entry.isNewMandate {
                            TagPill(text: "新授權週期", color: .indigo)
                        }
                        if entry.isAccelerating {
                            TagPill(text: "加碼", color: .green)
                        }
                        if entry.gapDays > 0 && (selectedBucket == .resumed || selectedBucket == .pausedRegular) {
                            TagPill(text: "停手 \(entry.gapDays) 日", color: .orange)
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(ProFormat.moneyHKD(entry.amountHKD))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                    if let chg = entry.amountChgPct {
                        Text("按日 \(ProFormat.pct(chg, decimals: 1, showSign: true))")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .foregroundColor(chg >= 0 ? .green : .red)
                    } else if let cum = entry.cumPct {
                        Text("累計 \(ProFormat.ratioPct(cum, decimals: 3))")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundColor(.orange)
                    }
                }
            }

            if let reason = entry.reasonTag, !reason.isEmpty {
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                if entry.shares > 0 {
                    Text("股數 \(BuybackFormatter.formatInt(entry.shares))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if let vwap = entry.vwap {
                    Text("均價 \(ProFormat.priceWithCode(vwap, currency: entry.curr))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if let d = entry.lastDate, (selectedBucket == .pausedRegular || selectedBucket == .resumed) {
                    Text("上次 \(d)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func bucketColor(_ bucket: SignalBucket) -> Color {
        switch bucket {
        case .newlyInitiated: return .purple
        case .resumed: return .teal
        case .continuing: return Color("AccentColor")
        case .stopped1d: return .orange
        case .pausedRegular: return .red
        }
    }
}

struct CodeSheetItem: Identifiable {
    let code: String
    var id: String { code }
}
