import PhotosUI
import SwiftData
import SwiftUI

struct QuickAddSheet: View {
    @Binding var destination: QuickAddDestination?
    @State private var current: QuickAddDestination
    let profile: WeddingProfile

    init(destination: Binding<QuickAddDestination?>, initialDestination: QuickAddDestination, profile: WeddingProfile) {
        _destination = destination
        _current = State(initialValue: initialDestination)
        self.profile = profile
    }

    var body: some View {
        NavigationStack {
            Group {
                switch current {
                case .menu:
                    QuickAddMenuView { selected in
                        current = selected
                    }
                case .expense:
                    AddExpenseForm(profile: profile) {
                        destination = nil
                    }
                case .payment:
                    AddPaymentForm {
                        destination = nil
                    }
                case .checklist:
                    AddChecklistForm {
                        destination = nil
                    }
                case .vendor:
                    AddVendorForm {
                        destination = nil
                    }
                case .category:
                    AddCategoryForm {
                        destination = nil
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Batal") {
                        destination = nil
                    }
                }
            }
        }
    }
}

struct QuickAddMenuView: View {
    let onSelect: (QuickAddDestination) -> Void

    var body: some View {
        List {
            Button {
                onSelect(.expense)
            } label: {
                Label("Catat Pengeluaran", systemImage: "minus.circle")
            }

            Button {
                onSelect(.payment)
            } label: {
                Label("Jadwal Pembayaran", systemImage: "calendar.badge.clock")
            }

            Button {
                onSelect(.checklist)
            } label: {
                Label("Tambah Checklist", systemImage: "checklist")
            }

            Button {
                onSelect(.vendor)
            } label: {
                Label("Tambah Vendor", systemImage: "person.crop.rectangle")
            }

            Button {
                onSelect(.category)
            } label: {
                Label("Tambah Kategori", systemImage: "folder.badge.plus")
            }
        }
        .navigationTitle("Tambah")
    }
}

struct AddExpenseForm: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]
    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var payments: [PaymentSchedule]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var transactions: [WeddingTransaction]

    let profile: WeddingProfile
    let onComplete: () -> Void

    @State private var title = ""
    @State private var amountText = ""
    @State private var date = Date()
    @State private var categoryID: UUID?
    @State private var budgetItemID: UUID?
    @State private var vendorID: UUID?
    @State private var paymentScheduleID: UUID?
    @State private var notes = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var receiptData: Data?
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Pengeluaran") {
                TextField("Judul", text: $title)
                AmountField(title: "Nominal", text: $amountText)
                DatePicker("Tanggal", selection: $date, displayedComponents: .date)
                Picker("Kategori", selection: $categoryID) {
                    Text("Pilih").tag(UUID?.none)
                    ForEach(activeCategories) { category in
                        Text(category.name).tag(Optional(category.id))
                    }
                }
                Picker("Rincian biaya", selection: $budgetItemID) {
                    Text("None").tag(UUID?.none)
                    ForEach(availableBudgetItems) { item in
                        Text(item.name).tag(Optional(item.id))
                    }
                }
            }

            Section("Vendor & pembayaran") {
                Picker("Vendor", selection: $vendorID) {
                    Text("None").tag(UUID?.none)
                    ForEach(activeVendors) { vendor in
                        Text(vendor.name).tag(Optional(vendor.id))
                    }
                }
                Picker("Jadwal pembayaran", selection: $paymentScheduleID) {
                    Text("None").tag(UUID?.none)
                    ForEach(availablePayments) { payment in
                        Text(payment.title).tag(Optional(payment.id))
                    }
                }
            }

            Section("Receipt") {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(receiptData == nil ? "Lampirkan foto receipt" : "Foto receipt terlampir", systemImage: "photo")
                }
            }

            Section("Catatan") {
                TextField("Catatan opsional", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    saveExpense()
                } label: {
                    Label("Simpan pengeluaran", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
        }
        .navigationTitle("Catat Pengeluaran")
        .onAppear {
            categoryID = categoryID ?? activeCategories.first?.id
        }
        .onChange(of: categoryID) {
            budgetItemID = nil
            paymentScheduleID = nil
            if let vendorID, !activeVendors.contains(where: { $0.id == vendorID }) {
                self.vendorID = nil
            }
        }
        .onChange(of: photoItem) { _, newValue in
            Task {
                if let newValue {
                    receiptData = try? await newValue.loadTransferable(type: Data.self)
                } else {
                    receiptData = nil
                }
            }
        }
    }

    private var activeCategories: [WeddingCategory] {
        categories.filter { !$0.isArchived }
    }

    private var activeVendors: [Vendor] {
        vendors.filter { vendor in
            guard !vendor.isArchived else { return false }
            guard let selectedCategoryID else { return true }
            return vendor.categoryID == nil || vendor.categoryID == selectedCategoryID
        }
    }

    private var selectedCategoryID: UUID? {
        categoryID ?? activeCategories.first?.id
    }

    private var availableBudgetItems: [BudgetItem] {
        guard let selectedCategoryID else { return [] }
        return budgetItems.filter { $0.categoryID == selectedCategoryID && !$0.isArchived }
    }

    private var availablePayments: [PaymentSchedule] {
        payments.filter { payment in
            FinanceCalculator.status(payment: payment, transactions: transactions) != .paid &&
                (vendorID == nil || payment.vendorID == vendorID) &&
                (selectedCategoryID == nil || payment.categoryID == nil || payment.categoryID == selectedCategoryID)
        }
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            AppFormatters.amount(from: amountText) > 0 &&
            selectedCategoryID != nil
    }

    private func saveExpense() {
        guard let categoryID = selectedCategoryID else { return }
        let transaction = WeddingTransaction(
            date: date,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: AppFormatters.amount(from: amountText),
            categoryID: categoryID,
            budgetItemID: budgetItemID,
            vendorID: vendorID,
            paymentScheduleID: paymentScheduleID,
            kind: paymentScheduleID == nil ? .expense : .payment,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(transaction)

        var savedReceipt: ReceiptAttachment?
        if let receiptData {
            do {
                let receipt = try ReceiptStore.save(data: receiptData, transactionID: transaction.id)
                savedReceipt = receipt
                transaction.receiptAttachmentID = receipt.id
                modelContext.insert(receipt)
            } catch {
                modelContext.delete(transaction)
                errorMessage = "Gagal menyimpan receipt: \(error.localizedDescription)"
                return
            }
        }

        if let paymentScheduleID, let payment = payments.first(where: { $0.id == paymentScheduleID }) {
            payment.status = .paid
            ReminderService.cancelPayment(id: payment.id)
        }

        do {
            try modelContext.save()
            onComplete()
        } catch {
            if let savedReceipt {
                try? ReceiptStore.delete(savedReceipt)
            }
            errorMessage = "Gagal menyimpan pengeluaran: \(error.localizedDescription)"
        }
    }
}

struct AddPaymentForm: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]
    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]

    let onComplete: () -> Void

    @State private var title = ""
    @State private var amountText = ""
    @State private var dueDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var categoryID: UUID?
    @State private var budgetItemID: UUID?
    @State private var vendorID: UUID?
    @State private var reminder: ReminderPreference = .threeDaysBefore
    @State private var notes = ""
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Jadwal pembayaran") {
                TextField("Judul", text: $title)
                AmountField(title: "Nominal tagihan", text: $amountText)
                DatePicker("Jatuh tempo", selection: $dueDate, displayedComponents: .date)
            }

            Section("Kaitan") {
                Picker("Kategori", selection: $categoryID) {
                    Text("None").tag(UUID?.none)
                    ForEach(activeCategories) { category in
                        Text(category.name).tag(Optional(category.id))
                    }
                }
                Picker("Rincian biaya", selection: $budgetItemID) {
                    Text("None").tag(UUID?.none)
                    ForEach(availableBudgetItems) { item in
                        Text(item.name).tag(Optional(item.id))
                    }
                }
                Picker("Vendor", selection: $vendorID) {
                    Text("None").tag(UUID?.none)
                    ForEach(activeVendors) { vendor in
                        Text(vendor.name).tag(Optional(vendor.id))
                    }
                }
            }

            Section("Reminder") {
                Picker("Ingatkan", selection: $reminder) {
                    ForEach(ReminderPreference.allCases) { preference in
                        Text(preference.label).tag(preference)
                    }
                }
            }

            Section("Catatan") {
                TextField("Catatan opsional", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    savePayment()
                } label: {
                    Label("Simpan jadwal", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
        }
        .navigationTitle("Jadwal Pembayaran")
        .onChange(of: categoryID) {
            budgetItemID = nil
            if let vendorID, !activeVendors.contains(where: { $0.id == vendorID }) {
                self.vendorID = nil
            }
        }
    }

    private var activeCategories: [WeddingCategory] {
        categories.filter { !$0.isArchived }
    }

    private var activeVendors: [Vendor] {
        vendors.filter { vendor in
            guard !vendor.isArchived else { return false }
            guard let categoryID else { return true }
            return vendor.categoryID == nil || vendor.categoryID == categoryID
        }
    }

    private var availableBudgetItems: [BudgetItem] {
        guard let categoryID else { return [] }
        return budgetItems.filter { $0.categoryID == categoryID && !$0.isArchived }
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            AppFormatters.amount(from: amountText) > 0
    }

    private var resolvedCategoryID: UUID? {
        categoryID ?? vendors.first(where: { $0.id == vendorID })?.categoryID
    }

    private func savePayment() {
        let payment = PaymentSchedule(
            vendorID: vendorID,
            categoryID: resolvedCategoryID,
            budgetItemID: budgetItemID,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            dueDate: dueDate,
            amountDue: AppFormatters.amount(from: amountText),
            reminder: reminder,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(payment)

        do {
            try modelContext.save()
            Task { await ReminderService.schedule(payment: payment) }
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan jadwal pembayaran: \(error.localizedDescription)"
        }
    }
}

struct AddChecklistForm: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    let onComplete: () -> Void

    @State private var title = ""
    @State private var deadline = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var categoryID: UUID?
    @State private var priority: ChecklistPriority = .normal
    @State private var reminder: ReminderPreference = .threeDaysBefore
    @State private var notes = ""
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Checklist") {
                TextField("Judul", text: $title)
                DatePicker("Deadline", selection: $deadline, displayedComponents: .date)
                Picker("Kategori", selection: $categoryID) {
                    Text("None").tag(UUID?.none)
                    ForEach(categories.filter { !$0.isArchived }) { category in
                        Text(category.name).tag(Optional(category.id))
                    }
                }
                Picker("Priority", selection: $priority) {
                    ForEach(ChecklistPriority.allCases) { priority in
                        Text(priority.label).tag(priority)
                    }
                }
                Picker("Reminder", selection: $reminder) {
                    ForEach(ReminderPreference.allCases) { preference in
                        Text(preference.label).tag(preference)
                    }
                }
            }

            Section("Catatan") {
                TextField("Catatan opsional", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    saveChecklist()
                } label: {
                    Label("Simpan checklist", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("Tambah Checklist")
    }

    private func saveChecklist() {
        let item = ChecklistItem(
            categoryID: categoryID,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            deadline: deadline,
            priority: priority,
            reminder: reminder,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(item)

        do {
            try modelContext.save()
            Task { await ReminderService.schedule(checklistItem: item) }
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan checklist: \(error.localizedDescription)"
        }
    }
}

struct AddVendorForm: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    let onComplete: () -> Void

    @State private var name = ""
    @State private var categoryID: UUID?
    @State private var contactName = ""
    @State private var phone = ""
    @State private var instagram = ""
    @State private var packageName = ""
    @State private var agreedAmountText = ""
    @State private var notes = ""
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Vendor") {
                TextField("Nama", text: $name)
                Picker("Kategori", selection: $categoryID) {
                    Text("None").tag(UUID?.none)
                    ForEach(categories.filter { !$0.isArchived }) { category in
                        Text(category.name).tag(Optional(category.id))
                    }
                }
                TextField("Contact person", text: $contactName)
                TextField("Phone / WhatsApp", text: $phone)
                    .keyboardType(.phonePad)
                TextField("Instagram", text: $instagram)
                    .textInputAutocapitalization(.never)
                TextField("Paket", text: $packageName)
                AmountField(title: "Nilai deal", text: $agreedAmountText)
            }

            Section("Catatan") {
                TextField("Catatan opsional", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    saveVendor()
                } label: {
                    Label("Simpan vendor", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("Tambah Vendor")
    }

    private func saveVendor() {
        let vendor = Vendor(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            categoryID: categoryID,
            contactName: contactName.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
            instagram: instagram.trimmingCharacters(in: .whitespacesAndNewlines),
            packageName: packageName.trimmingCharacters(in: .whitespacesAndNewlines),
            agreedAmount: AppFormatters.amount(from: agreedAmountText),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(vendor)

        do {
            try modelContext.save()
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan vendor: \(error.localizedDescription)"
        }
    }
}

struct AddCategoryForm: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    let onComplete: () -> Void

    @State private var name = ""
    @State private var icon = "folder"
    @State private var colorHex = "#7D9A83"
    @State private var startingBudgetText = ""
    @State private var errorMessage: String?

    private let colors = ["#7D9A83", "#D39BA6", "#B59B5F", "#6D8EA0", "#C47F68", "#8F8BB3"]
    private let icons = ["folder", "building.2", "camera.macro", "gift", "heart", "sparkles", "car", "doc.text"]

    var body: some View {
        Form {
            Section("Kategori") {
                TextField("Nama", text: $name)
                Picker("Icon", selection: $icon) {
                    ForEach(icons, id: \.self) { icon in
                        Label(icon, systemImage: icon).tag(icon)
                    }
                }
                Picker("Color", selection: $colorHex) {
                    ForEach(colors, id: \.self) { color in
                        HStack {
                            Circle().fill(Color(hex: color)).frame(width: 16, height: 16)
                            Text(color)
                        }
                        .tag(color)
                    }
                }
                AmountField(title: "Estimasi awal opsional", text: $startingBudgetText)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    saveCategory()
                } label: {
                    Label("Simpan kategori", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("Tambah Kategori")
    }

    private func saveCategory() {
        let category = WeddingCategory(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            icon: icon,
            colorHex: colorHex,
            sortOrder: (categories.map(\.sortOrder).max() ?? 0) + 1
        )
        modelContext.insert(category)

        let estimate = AppFormatters.amount(from: startingBudgetText)
        if estimate > 0 {
            modelContext.insert(BudgetItem(categoryID: category.id, name: "Rincian umum", plannedAmount: estimate, costStatus: .estimate))
        }

        do {
            try modelContext.save()
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan kategori: \(error.localizedDescription)"
        }
    }
}

struct AddBudgetItemForm: View {
    @Environment(\.modelContext) private var modelContext
    let category: WeddingCategory
    let existingItems: [BudgetItem]
    let onComplete: () -> Void

    @State private var name = ""
    @State private var amountText = ""
    @State private var status: CostItemStatus = .notSearched
    @State private var notes = ""
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Rincian biaya") {
                TextField("Nama", text: $name)
                AmountField(title: "Estimasi biaya (opsional)", text: $amountText)
                Picker("Status harga", selection: $status) {
                    ForEach(CostItemStatus.allCases) { status in
                        Text(status.label).tag(status)
                    }
                }
                TextField("Catatan", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    saveItem()
                } label: {
                    Label("Simpan rincian", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } footer: {
                Text("Estimasi boleh kosong. Status membantu membedakan kebutuhan yang belum dicari, masih estimasi, sudah quote, atau sudah deal.")
            }
        }
        .navigationTitle("Tambah Rincian")
    }

    private func saveItem() {
        let amount = AppFormatters.amount(from: amountText)
        let item = BudgetItem(
            categoryID: category.id,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            plannedAmount: amount,
            costStatus: status == .notSearched && amount > 0 ? .estimate : status,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sortOrder: (existingItems.map(\.sortOrder).max() ?? 0) + 1
        )
        modelContext.insert(item)

        do {
            try modelContext.save()
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan rincian biaya: \(error.localizedDescription)"
        }
    }
}
