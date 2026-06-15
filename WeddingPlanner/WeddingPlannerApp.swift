import SwiftData
import SwiftUI

@main
struct WeddingPlannerApp: App {
    private let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                WeddingProfile.self,
                WeddingCategory.self,
                BudgetItem.self,
                WeddingTransaction.self,
                Vendor.self,
                PaymentSchedule.self,
                ChecklistItem.self,
                ReceiptAttachment.self
            ])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create SwiftData container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
        .modelContainer(container)
    }
}
