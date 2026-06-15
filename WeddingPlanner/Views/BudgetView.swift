import SwiftData
import SwiftUI

struct BudgetView: View {
    @Environment(\.modelContext) private var modelContext
    let profile: WeddingProfile

    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]
    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var transactions: [WeddingTransaction]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var payments: [PaymentSchedule]
    @Query(sort: \ChecklistItem.deadline, order: .forward) private var checklistItems: [ChecklistItem]
    @Query(sort: \ReceiptAttachment.createdAt, order: .forward) private var receipts: [ReceiptAttachment]

    @State private var pendingCategoryDelete: CategoryDeleteTarget?
    @State private var deleteErrorMessage: String?

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    MetricView(title: "Keluar", value: AppFormatters.currency(spentTotal, code: profile.currencyCode), tint: AppTheme.rose)
                    MetricView(title: "Estimasi", value: AppFormatters.currency(estimatedTotal, code: profile.currencyCode), tint: AppTheme.ink)
                    MetricView(title: "Tagihan", value: AppFormatters.currency(unpaidTotal, code: profile.currencyCode), tint: unpaidTotal == 0 ? AppTheme.sage : AppTheme.gold)
                }
                if let targetAmount = profile.targetAmount, targetAmount > 0 {
                    ProgressView(value: min(Double(spentTotal) / Double(targetAmount), 1))
                        .tint(spentTotal > targetAmount ? .red : AppTheme.sage)
                    Text("Sisa target: \(AppFormatters.currency(targetAmount - spentTotal, code: profile.currencyCode))")
                        .font(.caption)
                        .foregroundStyle(targetAmount >= spentTotal ? AppTheme.sage : .red)
                } else if estimatedTotal > 0 {
                    ProgressView(value: min(Double(spentTotal) / Double(estimatedTotal), 1))
                        .tint(AppTheme.sage)
                    Text("Estimasi adalah patokan, bukan batas budget.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Kategori") {
                ForEach(activeCategories) { category in
                    NavigationLink {
                        CategoryDetailView(profile: profile, category: category)
                    } label: {
                        CategoryBudgetRow(
                            category: category,
                            estimated: FinanceCalculator.estimatedTotal(category: category, items: budgetItems),
                            spent: FinanceCalculator.spentTotal(category: category, transactions: transactions),
                            currencyCode: profile.currencyCode
                        )
                    }
                    .swipeActions(allowsFullSwipe: false) {
                        Button {
                            pendingCategoryDelete = CategoryDeleteTarget(category: category)
                        } label: {
                            Label("Hapus", systemImage: "trash")
                        }
                        .tint(.red)
                    }
                }
            }

            Section("Pengeluaran terbaru") {
                if transactions.isEmpty {
                    Text("Belum ada pengeluaran.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(transactions.prefix(8)) { transaction in
                        TransactionRow(transaction: transaction, categories: categories, budgetItems: budgetItems, vendors: vendors, currencyCode: profile.currencyCode)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 72)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .sheet(item: $pendingCategoryDelete) { category in
            DestructiveDeleteSheet(
                title: "Hapus \(category.name)?",
                message: categoryDeleteMessage(for: category.id),
                requiresTypedConfirmation: categoryHasLinkedData(category.id),
                onCancel: {
                    pendingCategoryDelete = nil
                },
                onDelete: {
                    pendingCategoryDelete = nil
                    deleteCategory(id: category.id)
                }
            )
        }
        .alert("Gagal menghapus", isPresented: Binding(
            get: { deleteErrorMessage != nil },
            set: { if !$0 { deleteErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { deleteErrorMessage = nil }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }

    private var activeCategories: [WeddingCategory] {
        categories.filter { !$0.isArchived }
    }

    private var estimatedTotal: Int {
        FinanceCalculator.estimatedTotal(items: budgetItems)
    }

    private var spentTotal: Int {
        FinanceCalculator.spentTotal(transactions: transactions)
    }

    private var unpaidTotal: Int {
        FinanceCalculator.unpaidPaymentTotal(payments: payments, transactions: transactions)
    }

    private func categoryHasLinkedData(_ categoryID: UUID) -> Bool {
        let itemIDs = Set(budgetItems.filter { $0.categoryID == categoryID }.map(\.id))
        return !itemIDs.isEmpty ||
            transactions.contains { $0.categoryID == categoryID || ($0.budgetItemID.map { itemIDs.contains($0) } ?? false) } ||
            payments.contains { $0.categoryID == categoryID || ($0.budgetItemID.map { itemIDs.contains($0) } ?? false) } ||
            vendors.contains { $0.categoryID == categoryID } ||
            checklistItems.contains { $0.categoryID == categoryID }
    }

    private func categoryDeleteMessage(for categoryID: UUID) -> String {
        let itemIDs = Set(budgetItems.filter { $0.categoryID == categoryID }.map(\.id))
        let linkedTransactions = transactions.filter { $0.categoryID == categoryID || ($0.budgetItemID.map { itemIDs.contains($0) } ?? false) }
        let linkedPayments = payments.filter { $0.categoryID == categoryID || ($0.budgetItemID.map { itemIDs.contains($0) } ?? false) }
        let linkedVendors = vendors.filter { $0.categoryID == categoryID }
        let linkedChecklist = checklistItems.filter { $0.categoryID == categoryID }
        let linkedItems = budgetItems.filter { $0.categoryID == categoryID }
        let total = linkedTransactions.reduce(0) { $0 + $1.amount }

        if linkedItems.isEmpty && linkedTransactions.isEmpty && linkedPayments.isEmpty && linkedVendors.isEmpty && linkedChecklist.isEmpty {
            return "Kategori ini belum punya data terkait. Data akan dihapus permanen."
        }

        return """
        Kategori ini punya \(linkedItems.count) rincian biaya, \(linkedTransactions.count) pengeluaran dengan total \(AppFormatters.currency(total, code: profile.currencyCode)), \(linkedPayments.count) jadwal pembayaran, \(linkedVendors.count) vendor, dan \(linkedChecklist.count) checklist.

        Menghapus kategori akan menghapus semua data terkait, kecuali vendor hanya dilepas kategorinya. Total biaya dan laporan akan berubah.
        """
    }

    private func deleteCategory(id categoryID: UUID) {
        do {
            try CostDeletionService.deleteCategory(
                id: categoryID,
                context: modelContext,
                categories: categories,
                budgetItems: budgetItems,
                transactions: transactions,
                payments: payments,
                vendors: vendors,
                checklistItems: checklistItems,
                receipts: receipts
            )
        } catch {
            deleteErrorMessage = error.localizedDescription
        }
    }
}

struct CategoryBudgetRow: View {
    let category: WeddingCategory
    let estimated: Int
    let spent: Int
    let currencyCode: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: category.icon)
                    .foregroundStyle(Color(hex: category.colorHex))
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name)
                        .font(.headline)
                    Text("\(AppFormatters.currency(spent, code: currencyCode)) keluar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(AppFormatters.currency(spent, code: currencyCode))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.rose)
            }
            if estimated > 0 {
                HStack {
                    Text("\(AppFormatters.currency(estimated, code: currencyCode)) estimasi")
                    Spacer()
                    Text("\(min(Int((Double(spent) / Double(estimated)) * 100), 999))% tercatat")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                ProgressView(value: min(Double(spent) / Double(estimated), 1))
                    .tint(Color(hex: category.colorHex))
            } else {
                Text("Belum ada estimasi")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct CategoryDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let profile: WeddingProfile
    @Bindable var category: WeddingCategory

    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var allBudgetItems: [BudgetItem]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var allTransactions: [WeddingTransaction]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var allPayments: [PaymentSchedule]
    @Query(sort: \ReceiptAttachment.createdAt, order: .forward) private var receipts: [ReceiptAttachment]

    @State private var activeSheet: CategoryDetailSheet?
    @State private var deleteErrorMessage: String?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label(category.name, systemImage: category.icon)
                            .font(.title3.bold())
                            .foregroundStyle(Color(hex: category.colorHex))
                        Spacer()
                    }
                    HStack(spacing: 12) {
                        MetricView(title: "Keluar", value: AppFormatters.currency(spent, code: profile.currencyCode), tint: AppTheme.rose)
                        MetricView(title: "Estimasi", value: AppFormatters.currency(estimated, code: profile.currencyCode), tint: AppTheme.ink)
                    }
                    if estimated > 0 {
                        ProgressView(value: min(Double(spent) / Double(estimated), 1))
                            .tint(Color(hex: category.colorHex))
                    } else {
                        Text("Belum ada estimasi untuk kategori ini.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listRowBackground(AppTheme.surface)

            Section {
                ForEach(categoryBudgetItems) { item in
                    Button {
                        activeSheet = .editBudgetItem(BudgetItemEditTarget(id: item.id))
                    } label: {
                        HStack(spacing: 8) {
                            BudgetItemRow(snapshot: BudgetItemRowSnapshot(item: item, spent: spent(for: item)), currencyCode: profile.currencyCode)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .swipeActions(allowsFullSwipe: false) {
                        Button {
                            activeSheet = .deleteBudgetItem(
                                BudgetItemDeleteTarget(
                                    item: item,
                                    linkedTransactions: transactions(for: item.id),
                                    currencyCode: profile.currencyCode
                                )
                            )
                        } label: {
                            Label("Hapus", systemImage: "trash")
                        }
                        .tint(.red)
                    }
                }

                Button {
                    activeSheet = .addBudgetItem
                } label: {
                    Label("Tambah rincian biaya", systemImage: "plus")
                }
            } header: {
                Text("Rincian biaya")
            } footer: {
                Text("Estimasi di sini adalah patokan pencatatan, bukan batas budget keras.")
            }

            Section("Pengeluaran") {
                if categoryTransactions.isEmpty {
                    Text("Belum ada pengeluaran untuk kategori ini.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(categoryTransactions) { transaction in
                        TransactionRow(transaction: transaction, categories: [category], budgetItems: allBudgetItems, vendors: vendors, currencyCode: profile.currencyCode)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .navigationTitle(category.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    activeSheet = .editCategory
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Edit kategori")
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .addBudgetItem:
                NavigationStack {
                    AddBudgetItemForm(category: category, existingItems: categoryBudgetItems) {
                        activeSheet = nil
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Batal") {
                                activeSheet = nil
                            }
                        }
                    }
                }

            case .editCategory:
                NavigationStack {
                    EditCategoryForm(category: category) {
                        activeSheet = nil
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Batal") {
                                activeSheet = nil
                            }
                        }
                    }
                }

            case .editBudgetItem(let target):
                NavigationStack {
                    BudgetItemEditorDestination(itemID: target.id, currencyCode: profile.currencyCode)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Batal") {
                                    activeSheet = nil
                                }
                            }
                        }
                    }

            case .deleteBudgetItem(let item):
                DestructiveDeleteSheet(
                    title: "Hapus \(item.name)?",
                    message: item.message,
                    requiresTypedConfirmation: item.requiresTypedConfirmation,
                    onCancel: {
                        activeSheet = nil
                    },
                    onDelete: {
                        let itemID = item.id
                        activeSheet = nil
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(180))
                            deleteBudgetItem(id: itemID)
                        }
                    }
                )
            }
        }
        .alert("Gagal menghapus", isPresented: Binding(
            get: { deleteErrorMessage != nil },
            set: { if !$0 { deleteErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { deleteErrorMessage = nil }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }
    private var categoryBudgetItems: [BudgetItem] {
        allBudgetItems.filter { $0.categoryID == category.id && !$0.isArchived }
    }

    private var categoryTransactions: [WeddingTransaction] {
        allTransactions.filter { $0.categoryID == category.id }
    }

    private var estimated: Int {
        FinanceCalculator.estimatedTotal(category: category, items: allBudgetItems)
    }

    private var spent: Int {
        FinanceCalculator.spentTotal(category: category, transactions: allTransactions)
    }

    private func spent(for item: BudgetItem) -> Int {
        categoryTransactions.filter { $0.budgetItemID == item.id }.reduce(0) { $0 + $1.amount }
    }

    private func transactions(for itemID: UUID) -> [WeddingTransaction] {
        allTransactions.filter { $0.budgetItemID == itemID }
    }

    private func deleteBudgetItem(id itemID: UUID) {
        do {
            try CostDeletionService.deleteBudgetItem(
                id: itemID,
                context: modelContext,
                budgetItems: allBudgetItems,
                transactions: allTransactions,
                payments: allPayments,
                receipts: receipts
            )
        } catch {
            deleteErrorMessage = error.localizedDescription
        }
    }
}

struct CategoryDeleteTarget: Identifiable {
    let id: UUID
    let name: String

    init(category: WeddingCategory) {
        id = category.id
        name = category.name
    }
}

struct BudgetItemDeleteTarget: Identifiable {
    let id: UUID
    let name: String
    let message: String
    let requiresTypedConfirmation: Bool

    init(item: BudgetItem, linkedTransactions: [WeddingTransaction], currencyCode: String) {
        id = item.id
        name = item.name
        requiresTypedConfirmation = !linkedTransactions.isEmpty
        if linkedTransactions.isEmpty {
            message = "Rincian biaya ini belum punya pengeluaran terkait. Data akan dihapus permanen."
        } else {
            let total = linkedTransactions.reduce(0) { $0 + $1.amount }
            message = """
            Rincian biaya ini punya \(linkedTransactions.count) pengeluaran terkait dengan total \(AppFormatters.currency(total, code: currencyCode)).

            Menghapusnya akan menghapus rincian biaya dan semua pengeluaran terkait. Total biaya dan laporan akan berubah.
            """
        }
    }
}

struct BudgetItemEditTarget: Identifiable {
    let id: UUID
}

enum CategoryDetailSheet: Identifiable {
    case addBudgetItem
    case editCategory
    case editBudgetItem(BudgetItemEditTarget)
    case deleteBudgetItem(BudgetItemDeleteTarget)

    var id: String {
        switch self {
        case .addBudgetItem:
            "add-budget-item"
        case .editCategory:
            "edit-category"
        case .editBudgetItem(let target):
            "edit-budget-item-\(target.id.uuidString)"
        case .deleteBudgetItem(let target):
            "delete-budget-item-\(target.id.uuidString)"
        }
    }
}

enum CostDeletionService {
    static func deleteCategory(
        id categoryID: UUID,
        context: ModelContext,
        categories: [WeddingCategory],
        budgetItems: [BudgetItem],
        transactions: [WeddingTransaction],
        payments: [PaymentSchedule],
        vendors: [Vendor],
        checklistItems: [ChecklistItem],
        receipts: [ReceiptAttachment]
    ) throws {
        guard let category = categories.first(where: { $0.id == categoryID }) else { return }

        let linkedItems = Array(budgetItems.filter { $0.categoryID == categoryID })
        let itemIDs = Set(linkedItems.map(\.id))
        let linkedTransactions = Array(transactions.filter { transaction in
            transaction.categoryID == categoryID || (transaction.budgetItemID.map { itemIDs.contains($0) } ?? false)
        })
        let receiptIDs = Set(linkedTransactions.compactMap(\.receiptAttachmentID))
        let linkedPayments = Array(payments.filter { payment in
            payment.categoryID == categoryID || (payment.budgetItemID.map { itemIDs.contains($0) } ?? false)
        })
        let linkedChecklist = Array(checklistItems.filter { $0.categoryID == categoryID })
        let linkedVendors = Array(vendors.filter { $0.categoryID == categoryID })
        let linkedReceipts = Array(receipts.filter { receiptIDs.contains($0.id) })

        for receipt in linkedReceipts {
            try ReceiptStore.delete(receipt)
            context.delete(receipt)
        }
        for transaction in linkedTransactions {
            context.delete(transaction)
        }
        for payment in linkedPayments {
            ReminderService.cancelPayment(id: payment.id)
            context.delete(payment)
        }
        for checklistItem in linkedChecklist {
            ReminderService.cancelChecklist(id: checklistItem.id)
            context.delete(checklistItem)
        }
        for vendor in linkedVendors {
            vendor.categoryID = nil
        }
        for item in linkedItems {
            context.delete(item)
        }
        context.delete(category)
        try context.save()
    }

    static func deleteBudgetItem(
        id itemID: UUID,
        context: ModelContext,
        budgetItems: [BudgetItem],
        transactions: [WeddingTransaction],
        payments: [PaymentSchedule],
        receipts: [ReceiptAttachment]
    ) throws {
        guard let item = budgetItems.first(where: { $0.id == itemID }) else { return }

        let linkedTransactions = Array(transactions.filter { $0.budgetItemID == itemID })
        let receiptIDs = Set(linkedTransactions.compactMap(\.receiptAttachmentID))
        let linkedReceipts = Array(receipts.filter { receiptIDs.contains($0.id) })

        for receipt in linkedReceipts {
            try ReceiptStore.delete(receipt)
            context.delete(receipt)
        }
        for transaction in linkedTransactions {
            context.delete(transaction)
        }
        for payment in payments where payment.budgetItemID == itemID {
            payment.budgetItemID = nil
        }
        context.delete(item)
        try context.save()
    }
}

struct BudgetItemRowSnapshot: Identifiable {
    let id: UUID
    let name: String
    let estimatedAmount: Int
    let costStatus: CostItemStatus
    let spent: Int

    init(item: BudgetItem, spent: Int) {
        id = item.id
        name = item.name
        estimatedAmount = item.estimatedAmount
        costStatus = item.costStatus
        self.spent = spent
    }
}

struct BudgetItemRow: View {
    let snapshot: BudgetItemRowSnapshot
    let currencyCode: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(snapshot.name)
                        .font(.subheadline.weight(.semibold))
                    Text(snapshot.costStatus.label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(statusTint)
                }
                Spacer()
                Text(snapshot.estimatedAmount > 0 ? AppFormatters.currency(snapshot.estimatedAmount, code: currencyCode) : "Belum ada estimasi")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("\(AppFormatters.currency(snapshot.spent, code: currencyCode)) keluar")
                Spacer()
                if snapshot.estimatedAmount > 0 {
                    Text("\(AppFormatters.currency(snapshot.estimatedAmount, code: currencyCode)) estimasi")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            if snapshot.estimatedAmount > 0 {
                ProgressView(value: min(Double(snapshot.spent) / Double(snapshot.estimatedAmount), 1))
                    .tint(AppTheme.sage)
            }
        }
        .padding(.vertical, 4)
    }

    private var statusTint: Color {
        switch snapshot.costStatus {
        case .notSearched: .secondary
        case .estimate: AppTheme.sage
        case .quote: AppTheme.gold
        case .deal: AppTheme.rose
        }
    }
}

struct BudgetItemEditorDestination: View {
    let itemID: UUID
    let currencyCode: String

    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]

    var body: some View {
        if let item = budgetItems.first(where: { $0.id == itemID }) {
            EditBudgetItemForm(item: item, currencyCode: currencyCode)
        } else {
            ContentUnavailableView(
                "Rincian sudah dihapus",
                systemImage: "trash",
                description: Text("Rincian biaya ini tidak lagi tersedia.")
            )
        }
    }
}

struct EditBudgetItemForm: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var item: BudgetItem
    let currencyCode: String

    @State private var amountText = ""
    @State private var status: CostItemStatus = .notSearched
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Rincian biaya") {
                TextField("Nama", text: $item.name)
                AmountField(title: "Estimasi biaya (opsional)", text: $amountText)
                Picker("Status harga", selection: $status) {
                    ForEach(CostItemStatus.allCases) { status in
                        Text(status.label).tag(status)
                    }
                }
                TextField("Catatan", text: $item.notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            Section {
                Button {
                    save()
                } label: {
                    Label("Simpan rincian", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            } footer: {
                Text("Nominal estimasi bersifat opsional dan tidak dianggap batas budget keras.")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Edit Rincian")
        .onAppear {
            amountText = item.estimatedAmount > 0 ? "\(item.estimatedAmount)" : ""
            status = item.costStatus
        }
    }

    private func save() {
        item.estimatedAmount = AppFormatters.amount(from: amountText)
        item.costStatus = status
        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = "Gagal menyimpan rincian: \(error.localizedDescription)"
        }
    }
}

struct TransactionRow: View {
    let transaction: WeddingTransaction
    let categories: [WeddingCategory]
    let budgetItems: [BudgetItem]
    let vendors: [Vendor]
    let currencyCode: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: transaction.kind == .payment ? "creditcard" : "cart")
                .foregroundStyle(transaction.kind == .payment ? AppTheme.gold : AppTheme.rose)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(AppFormatters.currency(transaction.amount, code: currencyCode))
                .font(.subheadline.weight(.semibold))
        }
        .padding(.vertical, 3)
    }

    private var detail: String {
        let categoryName = categories.first(where: { $0.id == transaction.categoryID })?.name
        let itemName = budgetItems.first(where: { $0.id == transaction.budgetItemID })?.name
        let vendorName = vendors.first(where: { $0.id == transaction.vendorID })?.name
        return [AppFormatters.shortDate(transaction.date), categoryName, itemName, vendorName]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }
}

struct DestructiveDeleteSheet: View {
    let title: String
    let message: String
    let requiresTypedConfirmation: Bool
    let onCancel: () -> Void
    let onDelete: () -> Void

    @State private var confirmationText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(message)
                        .foregroundStyle(.secondary)
                }

                if requiresTypedConfirmation {
                    Section {
                        TextField("Ketik DELETE", text: $confirmationText)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                    } footer: {
                        Text("Ketik DELETE untuk konfirmasi hapus permanen.")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("Hapus permanen", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(requiresTypedConfirmation && confirmationText != "DELETE")
                }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Batal") {
                        onCancel()
                    }
                }
            }
        }
    }
}

struct EditCategoryForm: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var category: WeddingCategory
    let onComplete: () -> Void

    @State private var errorMessage: String?

    private let colors = ["#7D9A83", "#D39BA6", "#B59B5F", "#6D8EA0", "#C47F68", "#8F8BB3"]
    private let icons = ["folder", "building.2", "camera.macro", "gift", "heart", "sparkles", "car", "doc.text"]

    var body: some View {
        Form {
            Section("Kategori") {
                TextField("Nama", text: $category.name)
                Picker("Icon", selection: $category.icon) {
                    ForEach(icons, id: \.self) { icon in
                        Label(icon, systemImage: icon).tag(icon)
                    }
                }
                Picker("Color", selection: $category.colorHex) {
                    ForEach(colors, id: \.self) { color in
                        HStack {
                            Circle().fill(Color(hex: color)).frame(width: 16, height: 16)
                            Text(color)
                        }
                        .tag(color)
                    }
                }
                Toggle("Arsipkan", isOn: $category.isArchived)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    save()
                } label: {
                    Label("Simpan kategori", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Edit Kategori")
    }

    private func save() {
        do {
            try modelContext.save()
            errorMessage = nil
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan kategori: \(error.localizedDescription)"
        }
    }
}
