import Foundation
import StoreKit
import SwiftUI

enum ProProductID {
    static let monthly = "hk.gemcodex.buyback.pro.monthly"
    static let yearly = "hk.gemcodex.buyback.pro.yearly"
    static let all: [String] = [monthly, yearly]
}

@MainActor
final class SubscriptionManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs: Set<String> = []
    @Published private(set) var activeExpirationDate: Date?
    @Published private(set) var isTrialPeriod: Bool = false
    @Published private(set) var isLoadingProducts: Bool = false
    @Published private(set) var isPurchasing: Bool = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    @AppStorage("isResearcherPreviewEnabled") var isResearcherPreviewEnabled: Bool = false {
        didSet {
            objectWillChange.send()
        }
    }

    private var updatesTask: Task<Void, Never>?

    var hasActiveStoreSubscription: Bool {
        !purchasedProductIDs.isEmpty
    }

    var isProUnlocked: Bool {
        hasActiveStoreSubscription || isResearcherPreviewEnabled
    }

    var monthlyProduct: Product? {
        products.first { $0.id == ProProductID.monthly }
    }

    var yearlyProduct: Product? {
        products.first { $0.id == ProProductID.yearly }
    }

    var activePlanLabel: String {
        if purchasedProductIDs.contains(ProProductID.yearly) {
            return "Pro 年費訂閱（每年 180 港元）"
        }
        if purchasedProductIDs.contains(ProProductID.monthly) {
            return isTrialPeriod ? "Pro 7 日免費試用中" : "Pro 月費訂閱（每月 18 港元）"
        }
        if isResearcherPreviewEnabled {
            return "研究員預覽模式（已解鎖 Pro）"
        }
        return "免費基礎版"
    }

    init() {
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await updateEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }

        do {
            let fetched = try await Product.products(for: ProProductID.all)
            products = fetched.sorted { lhs, rhs in
                if lhs.id == ProProductID.monthly { return true }
                if rhs.id == ProProductID.monthly { return false }
                return lhs.price < rhs.price
            }
        } catch {
            // Keep UI functional in offline or unconfigured sandbox environments
            errorMessage = "暫未能讀取 App Store 訂閱項目：\(error.localizedDescription)"
        }
    }

    func purchase(_ product: Product) async -> Bool {
        isPurchasing = true
        errorMessage = nil
        infoMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updateEntitlements()
                await transaction.finish()
                infoMessage = "已成功啟用港股回購監察 Pro。"
                return true
            case .userCancelled:
                return false
            case .pending:
                infoMessage = "交易正在等待批核（例如家人共享或付款驗證）。"
                return false
            @unknown default:
                errorMessage = "未知的購買狀態，請稍後重試。"
                return false
            }
        } catch {
            errorMessage = "購買未能完成：\(error.localizedDescription)"
            return false
        }
    }

    func updateEntitlements() async {
        var validIDs: Set<String> = []
        var latestExpiry: Date?
        var trialActive = false

        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                guard transaction.revocationDate == nil else { continue }
                guard ProProductID.all.contains(transaction.productID) else { continue }

                if let exp = transaction.expirationDate, exp < Date() {
                    continue
                }

                validIDs.insert(transaction.productID)
                if let exp = transaction.expirationDate {
                    if latestExpiry == nil || exp > latestExpiry! {
                        latestExpiry = exp
                    }
                }
                if #available(iOS 17.2, *) {
                    if transaction.offer?.paymentMode == .freeTrial {
                        trialActive = true
                    }
                } else if transaction.offerType == .introductory {
                    trialActive = true
                }
            } catch {
                continue
            }
        }

        purchasedProductIDs = validIDs
        activeExpirationDate = latestExpiry
        isTrialPeriod = trialActive
    }

    func restorePurchases() async {
        isPurchasing = true
        errorMessage = nil
        infoMessage = nil
        defer { isPurchasing = false }

        do {
            try await AppStore.sync()
            await updateEntitlements()
            if hasActiveStoreSubscription {
                infoMessage = "已成功恢復 Pro 訂閱資格。"
            } else {
                infoMessage = "目前帳戶未找到有效的 Pro 訂閱紀錄。"
            }
        } catch {
            errorMessage = "恢復購買失敗：\(error.localizedDescription)"
        }
    }

    func priceDisplay(for productID: String) -> String {
        if let product = products.first(where: { $0.id == productID }) {
            let formatted = Self.decimalPriceString(product.price)
            let code = product.priceFormatStyle.currencyCode
            if code.uppercased() == "HKD" {
                return "\(formatted) 港元"
            }
            return "\(formatted) \(code)"
        }
        return productID == ProProductID.yearly ? "180 港元" : "18 港元"
    }

    private static func decimalPriceString(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        let doubleVal = number.doubleValue
        if doubleVal.rounded() == doubleVal {
            return String(Int(doubleVal.rounded()))
        }
        return String(format: "%.2f", doubleVal)
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                do {
                    let transaction = try self.checkVerifiedNonIsolated(result)
                    await self.updateEntitlements()
                    await transaction.finish()
                } catch {
                    continue
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        try checkVerifiedNonIsolated(result)
    }

    nonisolated private func checkVerifiedNonIsolated<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
}
