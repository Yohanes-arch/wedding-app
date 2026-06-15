import SwiftData
import SwiftUI

struct HomeView: View {
    let profile: WeddingProfile

    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]
    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var transactions: [WeddingTransaction]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var payments: [PaymentSchedule]
    @Query(sort: \ChecklistItem.deadline, order: .forward) private var checklistItems: [ChecklistItem]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                countdownCard
                budgetCard
                upcomingPaymentsCard
                overdueChecklistCard
                recentTransactionsCard
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 72)
        }
        .background(AppTheme.background)
    }

    private var activeCostItems: [BudgetItem] {
        budgetItems.filter { !$0.isArchived }
    }

    private var estimatedTotal: Int {
        FinanceCalculator.estimatedTotal(items: activeCostItems)
    }

    private var spentTotal: Int {
        FinanceCalculator.spentTotal(transactions: transactions)
    }

    private var unpaidTotal: Int {
        FinanceCalculator.unpaidPaymentTotal(payments: payments, transactions: transactions)
    }

    private var countdownCard: some View {
        SummaryCard(title: "Hari pernikahan", systemImage: "heart.fill") {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(max(0, FinanceCalculator.daysUntil(profile.weddingDate)))")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.rose)
                    Text("hari menuju \(AppFormatters.shortDate(profile.weddingDate))")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(profile.groomName) & \(profile.brideName)")
                        .font(.headline)
                    Text(profile.city.isEmpty ? "Profil wedding" : profile.city)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var budgetCard: some View {
        SummaryCard(title: "Ringkasan biaya", systemImage: "chart.pie.fill") {
            HStack(spacing: 12) {
                MetricView(title: "Estimasi", value: AppFormatters.currency(estimatedTotal, code: profile.currencyCode), tint: AppTheme.ink)
                MetricView(title: "Keluar", value: AppFormatters.currency(spentTotal, code: profile.currencyCode), tint: AppTheme.rose)
                MetricView(title: "Tagihan", value: AppFormatters.currency(unpaidTotal, code: profile.currencyCode), tint: unpaidTotal == 0 ? AppTheme.sage : AppTheme.gold)
            }

            if let targetAmount = profile.targetAmount, targetAmount > 0 {
                Divider()
                HStack(spacing: 12) {
                    MetricView(title: "Target", value: AppFormatters.currency(targetAmount, code: profile.currencyCode), tint: AppTheme.ink)
                    MetricView(title: "Sisa Target", value: AppFormatters.currency(targetAmount - spentTotal, code: profile.currencyCode), tint: targetAmount >= spentTotal ? AppTheme.sage : .red)
                }
                ProgressView(value: min(Double(spentTotal) / Double(targetAmount), 1))
                    .tint(spentTotal > targetAmount ? .red : AppTheme.sage)
            } else if estimatedTotal > 0 {
                ProgressView(value: min(Double(spentTotal) / Double(estimatedTotal), 1))
                    .tint(AppTheme.sage)
            } else {
                Text("Belum ada estimasi biaya. Kamu tetap bisa langsung catat pengeluaran.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var upcomingPaymentsCard: some View {
        let upcoming = payments
            .filter { FinanceCalculator.status(payment: $0, transactions: transactions) != .paid }
            .prefix(4)

        return SummaryCard(title: "Jadwal pembayaran", systemImage: "calendar.badge.clock") {
            if upcoming.isEmpty {
                Text("Tidak ada tagihan belum dibayar.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(upcoming)) { payment in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(payment.title)
                                .font(.subheadline.weight(.semibold))
                            Text(AppFormatters.shortDate(payment.dueDate))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(AppFormatters.currency(payment.amountDue, code: profile.currencyCode))
                            .font(.subheadline.weight(.semibold))
                    }
                    Divider()
                }
            }
        }
    }

    private var overdueChecklistCard: some View {
        let overdue = checklistItems
            .filter { $0.status != .done && $0.deadline.startOfDay < Date().startOfDay }
            .prefix(4)

        return SummaryCard(title: "Checklist terlambat", systemImage: "exclamationmark.triangle.fill") {
            if overdue.isEmpty {
                Text("Tidak ada checklist terlambat.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(overdue)) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                        Text(AppFormatters.shortDate(item.deadline))
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    Divider()
                }
            }
        }
    }

    private var recentTransactionsCard: some View {
        SummaryCard(title: "Pengeluaran terbaru", systemImage: "clock.arrow.circlepath") {
            if transactions.isEmpty {
                Text("Belum ada pengeluaran.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(transactions.prefix(5)) { transaction in
                    TransactionRow(transaction: transaction, categories: categories, budgetItems: budgetItems, vendors: vendors, currencyCode: profile.currencyCode)
                    Divider()
                }
            }
        }
    }
}

struct ProfileSidebarOverlay: View {
    @Environment(\.modelContext) private var modelContext
    let profile: WeddingProfile
    @Binding var isPresented: Bool

    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]
    @Query(sort: \BudgetItem.sortOrder, order: .forward) private var budgetItems: [BudgetItem]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var transactions: [WeddingTransaction]
    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var payments: [PaymentSchedule]
    @Query(sort: \ChecklistItem.deadline, order: .forward) private var checklistItems: [ChecklistItem]
    @Query(sort: \ReceiptAttachment.createdAt, order: .forward) private var receipts: [ReceiptAttachment]
    @Query(sort: \WeddingProfile.createdAt, order: .forward) private var profiles: [WeddingProfile]

    @State private var showingProfileEditor = false
    @State private var pendingReset: ResetTarget?
    @State private var resetErrorMessage: String?

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color.black.opacity(0.24)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.snappy(duration: 0.28)) {
                            isPresented = false
                        }
                    }

                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Profil")
                                .font(.title2.bold())
                            Text("\(profile.groomName) & \(profile.brideName)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            withAnimation(.snappy(duration: 0.28)) {
                                isPresented = false
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("Tutup profil")
                    }

                    Button {
                        showingProfileEditor = true
                    } label: {
                        Label("Edit Profil Wedding", systemImage: "person.crop.circle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.borderedProminent)

                    Divider()

                    ExportPanel(
                        profile: profile,
                        categories: categories,
                        budgetItems: budgetItems,
                        transactions: transactions,
                        vendors: vendors,
                        payments: payments
                    )

                    Divider()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Reset")
                            .font(.headline)
                        Button(role: .destructive) {
                            pendingReset = .budgetAndChecklist
                        } label: {
                            Label("Reset Biaya & Checklist", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.bordered)

                        Button(role: .destructive) {
                            pendingReset = .allData
                        } label: {
                            Label("Reset App ke Awal", systemImage: "trash")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.bordered)
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("V2 later")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            Text("Settings, iCloud sync, dan multi-wedding support bisa masuk di sini nanti.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
                .frame(width: min(proxy.size.width * 0.84, 360))
                .frame(maxHeight: .infinity, alignment: .topLeading)
                .background(AppTheme.background)
                .clipShape(UnevenRoundedRectangle(cornerRadii: .init(bottomTrailing: 18, topTrailing: 18)))
                .shadow(color: .black.opacity(0.18), radius: 24, x: 8, y: 0)
            }
        }
        .sheet(isPresented: $showingProfileEditor) {
            NavigationStack {
                EditWeddingProfileForm(profile: profile) {
                    showingProfileEditor = false
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Batal") {
                            showingProfileEditor = false
                        }
                    }
                }
            }
        }
        .sheet(item: $pendingReset) { target in
            DestructiveDeleteSheet(
                title: target.title,
                message: target.message,
                requiresTypedConfirmation: true,
                onCancel: {
                    pendingReset = nil
                },
                onDelete: {
                    pendingReset = nil
                    do {
                        switch target {
                        case .budgetAndChecklist:
                            try resetBudgetAndChecklist()
                        case .allData:
                            withAnimation(.snappy(duration: 0.28)) {
                                isPresented = false
                            }
                            try resetAllData()
                        }
                    } catch {
                        resetErrorMessage = "Gagal reset data: \(error.localizedDescription)"
                    }
                }
            )
        }
        .alert("Reset gagal", isPresented: Binding(
            get: { resetErrorMessage != nil },
            set: { if !$0 { resetErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { resetErrorMessage = nil }
        } message: {
            Text(resetErrorMessage ?? "")
        }
    }

    private func resetBudgetAndChecklist() throws {
        for payment in payments {
            ReminderService.cancelPayment(id: payment.id)
            modelContext.delete(payment)
        }
        for checklistItem in checklistItems {
            ReminderService.cancelChecklist(id: checklistItem.id)
            modelContext.delete(checklistItem)
        }
        for receipt in receipts {
            try ReceiptStore.delete(receipt)
            modelContext.delete(receipt)
        }
        for transaction in transactions {
            modelContext.delete(transaction)
        }
        for budgetItem in budgetItems {
            modelContext.delete(budgetItem)
        }
        for category in categories {
            modelContext.delete(category)
        }
        for vendor in vendors {
            vendor.categoryID = nil
        }
        try modelContext.save()
    }

    private func resetAllData() throws {
        for payment in payments {
            ReminderService.cancelPayment(id: payment.id)
            modelContext.delete(payment)
        }
        for checklistItem in checklistItems {
            ReminderService.cancelChecklist(id: checklistItem.id)
            modelContext.delete(checklistItem)
        }
        for receipt in receipts {
            try ReceiptStore.delete(receipt)
            modelContext.delete(receipt)
        }
        for transaction in transactions {
            modelContext.delete(transaction)
        }
        for budgetItem in budgetItems {
            modelContext.delete(budgetItem)
        }
        for category in categories {
            modelContext.delete(category)
        }
        for vendor in vendors {
            modelContext.delete(vendor)
        }
        for profile in profiles {
            modelContext.delete(profile)
        }
        try modelContext.save()
    }
}

enum ResetTarget: String, Identifiable {
    case budgetAndChecklist
    case allData

    var id: String { rawValue }

    var title: String {
        switch self {
        case .budgetAndChecklist: "Reset Biaya & Checklist?"
        case .allData: "Reset App ke Awal?"
        }
    }

    var message: String {
        switch self {
        case .budgetAndChecklist:
            """
            Ini akan menghapus semua kategori, rincian biaya, pengeluaran, jadwal pembayaran, receipt, dan checklist.

            Vendor dan profil wedding tetap ada, tapi kategori vendor akan dikosongkan. Ketik DELETE untuk lanjut.
            """
        case .allData:
            """
            Ini akan menghapus profil wedding dan semua data lokal. App akan kembali ke onboarding awal.

            Ketik DELETE untuk lanjut.
            """
        }
    }
}

struct EditWeddingProfileForm: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var profile: WeddingProfile
    let onComplete: () -> Void

    @State private var guestEstimateText: String
    @State private var targetAmountText: String
    @State private var errorMessage: String?

    init(profile: WeddingProfile, onComplete: @escaping () -> Void) {
        self.profile = profile
        self.onComplete = onComplete
        _guestEstimateText = State(initialValue: "\(profile.guestEstimate)")
        _targetAmountText = State(initialValue: profile.targetAmount.map(String.init) ?? "")
    }

    var body: some View {
        Form {
            Section("Wedding profile") {
                TextField("Nama mempelai pria", text: $profile.groomName)
                TextField("Nama mempelai wanita", text: $profile.brideName)
                DatePicker("Tanggal wedding", selection: $profile.weddingDate, displayedComponents: .date)
                TextField("Kota", text: $profile.city)
                TextField("Estimasi tamu", text: $guestEstimateText)
                    .keyboardType(.numberPad)
                AmountField(title: "Target total biaya (opsional)", text: $targetAmountText)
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
                    Label("Simpan profil", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Profil Wedding")
    }

    private func save() {
        profile.guestEstimate = Int(guestEstimateText.filter(\.isNumber)) ?? profile.guestEstimate
        let targetAmount = AppFormatters.amount(from: targetAmountText)
        profile.targetAmount = targetAmount > 0 ? targetAmount : nil
        profile.updatedAt = Date()
        do {
            try modelContext.save()
            onComplete()
        } catch {
            errorMessage = "Gagal menyimpan profile: \(error.localizedDescription)"
        }
    }
}

struct ExportPanel: View {
    let profile: WeddingProfile
    let categories: [WeddingCategory]
    let budgetItems: [BudgetItem]
    let transactions: [WeddingTransaction]
    let vendors: [Vendor]
    let payments: [PaymentSchedule]

    @State private var csvURL: URL?
    @State private var pdfURL: URL?
    @State private var errorMessage: String?

    var body: some View {
        SummaryCard(title: "Laporan", systemImage: "square.and.arrow.up") {
            HStack {
                Button {
                    makeCSV()
                } label: {
                    Label("CSV", systemImage: "tablecells")
                }
                .buttonStyle(.bordered)

                Button {
                    makePDF()
                } label: {
                    Label("PDF", systemImage: "doc.richtext")
                }
                .buttonStyle(.bordered)

                Spacer()
            }

            if let csvURL {
                ShareLink(item: csvURL) {
                    Label("Bagikan export CSV", systemImage: "square.and.arrow.up")
                }
            }

            if let pdfURL {
                ShareLink(item: pdfURL) {
                    Label("Bagikan ringkasan PDF", systemImage: "square.and.arrow.up")
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    private func makeCSV() {
        do {
            csvURL = try ExportService.makeCSV(
                profile: profile,
                categories: categories,
                budgetItems: budgetItems,
                transactions: transactions,
                vendors: vendors,
                payments: payments
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func makePDF() {
        do {
            pdfURL = try ExportService.makePDF(
                profile: profile,
                categories: categories,
                budgetItems: budgetItems,
                transactions: transactions,
                vendors: vendors,
                payments: payments
            )
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
