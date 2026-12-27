import SwiftUI

struct AccountSettingsView: View {
    @EnvironmentObject private var subscription: SubscriptionManager
    @EnvironmentObject private var proDB: ProDatabaseService
    @State private var showingPaywall = false

    var body: some View {
        NavigationStack {
            List {
                // Subscription Status
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: subscription.isProUnlocked ? "crown.fill" : "person.crop.circle")
                                .font(.title2)
                                .foregroundColor(subscription.isProUnlocked ? .orange : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(subscription.activePlanLabel)
                                    .font(.headline)
                                Text(subscription.isProUnlocked ? "已解鎖全部 2024–至今資料庫與估值工具" : "訂閱費用：每月 18 港元（享 7 日免費試用）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if let exp = subscription.activeExpirationDate {
                            Text("有效至：\(Self.formatHKTDate(exp))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        if !subscription.hasActiveStoreSubscription {
                            Button {
                                showingPaywall = true
                            } label: {
                                Label("升級 Pro／7 日免費試用（每月 18 港元）", systemImage: "sparkles")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        Button {
                            Task { await subscription.restorePurchases() }
                        } label: {
                            HStack {
                                Text("恢復購買")
                                Spacer()
                                if subscription.isPurchasing {
                                    ProgressView()
                                }
                            }
                        }
                        .font(.subheadline)
                    }
                    .padding(.vertical, 4)

                    if let msg = subscription.infoMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                    if let err = subscription.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                } header: {
                    Text("訂閱狀態")
                }

                // Owner / Researcher Preview Mode
                Section {
                    Toggle(isOn: $subscription.isResearcherPreviewEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("研究員預覽模式")
                                .font(.subheadline.weight(.semibold))
                            Text("在無 Apple Sandbox 帳戶的情況下，於模擬器直接檢視全部 Pro 功能。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("開發與預覽")
                }

                // Database Sync Metadata
                Section {
                    CompactKVRow(
                        label: "覆蓋交易日期",
                        value: proDB.coverageSpanText
                    )
                    CompactKVRow(
                        label: "歷史回購紀錄數",
                        value: "\(BuybackFormatter.formatInt(proDB.totalRecordsCount)) 筆"
                    )
                    CompactKVRow(
                        label: "覆蓋港股數目",
                        value: "\(BuybackFormatter.formatInt(proDB.totalCompaniesCount)) 隻"
                    )
                    CompactKVRow(
                        label: "已快取年份分片",
                        value: proDB.loadedYears.isEmpty
                            ? "尚未載入"
                            : proDB.loadedYears.sorted().map(String.init).joined(separator: "、")
                    )
                    CompactKVRow(
                        label: "5 年財報覆蓋",
                        value: "\(BuybackFormatter.formatInt(proDB.financialsByCode.count)) 隻"
                    )
                    CompactKVRow(
                        label: "最後更新（HKT）",
                        value: proDB.lastUpdatedHKT
                    )

                    Button {
                        Task {
                            await proDB.syncAll(force: true)
                            await proDB.ensureAllHistoryShardsLoaded()
                        }
                    } label: {
                        HStack {
                            Label("手動同步全量離線資料庫", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if proDB.isSyncing || proDB.isLoadingFullHistory {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(proDB.isSyncing || proDB.isLoadingFullHistory)

                    if let msg = proDB.lastSyncMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let err = proDB.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                } header: {
                    Text("離線歷史資料庫")
                }

                // Official Links & Disclaimers
                Section {
                    Link(destination: URL(string: "https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh")!) {
                        Label("開啟港交所披露易官方網站", systemImage: "safari")
                    }
                    Link(destination: URL(string: "https://gemcodex.github.io/hkex-buyback-monitor/")!) {
                        Label("開啟港股回購監察網頁版", systemImage: "globe")
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tier-2 結構化財報，待核實港交所年報原件")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.orange)
                        Text("每日回購數據來自港交所官方主板披露報表；5 年損益表、資產負債表及現金流量表為結構化 Tier-2 財報資料，投資決策前請核對港交所官方年報／中報原件頁碼。股息稅率口徑：非 H 股 0%、H 股及紅籌股 10%。全程式不構成任何投資建議。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("官方來源與免責聲明")
                }
            }
            .navigationTitle("Pro 帳戶")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingPaywall) {
                PaywallSheet()
            }
        }
    }

    private static func formatHKTDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Asia/Hong_Kong")
        f.dateFormat = "yyyy-MM-dd HH:mm HKT"
        return f.string(from: date)
    }
}
