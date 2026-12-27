import SwiftUI

@main
struct HKEXBuybackApp: App {
    @StateObject private var subscription = SubscriptionManager()
    @StateObject private var proDB = ProDatabaseService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(subscription)
                .environmentObject(proDB)
                .task {
                    await proDB.initialLoad()
                }
        }
    }
}
