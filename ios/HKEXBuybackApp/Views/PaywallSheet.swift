import StoreKit
import SwiftUI

struct PaywallSheet: View {
    @EnvironmentObject private var subscription: SubscriptionManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlanID: String = ProProductID.monthly

    private let featureRows: [(feature: String, free: String, pro: String)] = [
        ("今日港交所主板回購日報", "完整", "完整"),
        ("中文 Excel（3 分頁匯出）", "完整", "完整"),
        ("2024 年至今歷史全量庫", "近 10 日", "全量離線快取"),
        ("雙交易日異動對比引擎", "預覽", "任意日期 + 5 桶"),
        ("進階回購篩選器與 CSV", "基礎搜尋", "機構預設 + 匯出"),
        ("5 年三表 IFRS 財報", "鎖定", "完整解鎖"),
        ("嚴格淨現金／FCF／紅線", "鎖定", "完整解鎖"),
        ("稅後總回報與三情景估值", "鎖定", "互動滑桿"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroHeader
                    planCards
                    primaryCTASection
                    comparisonTable
                    restoreAndLegalSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("港股回購監察 Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("關閉") { dismiss() }
                }
            }
            .task {
                if subscription.products.isEmpty {
                    await subscription.loadProducts()
                }
            }
        }
    }

    private var heroHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color("AccentColor"), Color.blue.opacity(0.75)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 64, height: 64)
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
            }

            Text("機構級港股回購與估值工具")
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)

            Text("掌握 2024 年至今全量官方回購紀錄、異動對比信號、嚴格淨現金／自由現金流核查及三情景估值模型。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 8)
    }

    private var planCards: some View {
        VStack(spacing: 10) {
            planCard(
                id: ProProductID.monthly,
                badge: "7 日免費試用",
                title: "Pro 月費計劃",
                priceText: "每月 \(subscription.priceDisplay(for: ProProductID.monthly))",
                subtitle: "先享 7 日免費試用，其後每月自動續訂，可隨時取消",
                highlight: selectedPlanID == ProProductID.monthly
            )

            planCard(
                id: ProProductID.yearly,
                badge: "省 17%",
                title: "Pro 年費計劃",
                priceText: "每年 \(subscription.priceDisplay(for: ProProductID.yearly))",
                subtitle: "折合每月僅 15 港元，適合長期港股價值投資者",
                highlight: selectedPlanID == ProProductID.yearly
            )
        }
    }

    private func planCard(
        id: String,
        badge: String,
        title: String,
        priceText: String,
        subtitle: String,
        highlight: Bool
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                selectedPlanID = id
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    TagPill(text: badge, color: id == ProProductID.yearly ? .green : .orange, filled: true)
                    Spacer()
                    Image(systemName: highlight ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(highlight ? Color("AccentColor") : .secondary)
                }
                Text(priceText)
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundColor(Color("AccentColor"))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(highlight ? Color("AccentColor") : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var primaryCTASection: some View {
        VStack(spacing: 8) {
            if let msg = subscription.infoMessage {
                Text(msg)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.green)
                    .multilineTextAlignment(.center)
            }
            if let err = subscription.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundColor(.orange)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task {
                    if let product = subscription.products.first(where: { $0.id == selectedPlanID }) {
                        let ok = await subscription.purchase(product)
                        if ok { dismiss() }
                    } else {
                        await subscription.loadProducts()
                        if let product = subscription.products.first(where: { $0.id == selectedPlanID }) {
                            let ok = await subscription.purchase(product)
                            if ok { dismiss() }
                        } else {
                            subscription.infoMessage = "目前為模擬器／未連結 App Store 環境；可於「Pro 帳戶」開啟研究員預覽模式。"
                        }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if subscription.isPurchasing {
                        ProgressView().tint(.white)
                    }
                    Text(selectedPlanID == ProProductID.monthly ? "開始 7 日免費試用（每月 18 港元）" : "立即訂閱年費計劃（每年 180 港元）")
                        .font(.subheadline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .disabled(subscription.isPurchasing)
        }
    }

    private var comparisonTable: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("功能比較")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("免費版")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 68, alignment: .trailing)
                Text("Pro")
                    .font(.caption.weight(.bold))
                    .foregroundColor(Color("AccentColor"))
                    .frame(width: 84, alignment: .trailing)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.tertiarySystemGroupedBackground))

            ForEach(Array(featureRows.enumerated()), id: \.offset) { idx, row in
                HStack(spacing: 8) {
                    Text(row.feature)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(row.free)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 68, alignment: .trailing)
                    Text(row.pro)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(Color("AccentColor"))
                        .frame(width: 84, alignment: .trailing)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                if idx < featureRows.count - 1 {
                    Divider().padding(.leading, 12)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var restoreAndLegalSection: some View {
        VStack(spacing: 10) {
            Button {
                Task { await subscription.restorePurchases() }
            } label: {
                Text("恢復已購買的訂閱")
                    .font(.subheadline.weight(.semibold))
            }
            .disabled(subscription.isPurchasing)

            Text("確認購買後將透過你的 Apple 帳戶扣款。除非於當期結束前最少 24 小時關閉自動續訂，否則訂閱會自動續期。你可隨時於系統「設定 ＞ Apple 帳戶 ＞ 訂閱項目」管理或取消訂閱。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 18) {
                Link("私隱政策", destination: URL(string: "https://gemcodex.github.io/hkex-buyback-monitor/")!)
                Link("使用條款", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            }
            .font(.caption2.weight(.medium))
        }
        .padding(.vertical, 4)
    }
}
