import SwiftData
import SwiftUI

struct VendorsView: View {
    let profile: WeddingProfile

    @Query(sort: \Vendor.name, order: .forward) private var vendors: [Vendor]
    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var payments: [PaymentSchedule]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var transactions: [WeddingTransaction]
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    MetricView(title: "Vendor", value: "\(activeVendors.count)", tint: AppTheme.ink)
                    MetricView(title: "Belum Bayar", value: AppFormatters.currency(unpaidTotal, code: profile.currencyCode), tint: unpaidTotal == 0 ? AppTheme.sage : AppTheme.rose)
                    MetricView(title: "Segera", value: "\(dueSoonCount)", tint: dueSoonCount == 0 ? AppTheme.sage : AppTheme.gold)
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Vendor") {
                if activeVendors.isEmpty {
                    Text("Belum ada vendor.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(activeVendors) { vendor in
                        NavigationLink {
                            VendorDetailView(profile: profile, vendor: vendor)
                        } label: {
                            VendorRow(vendor: vendor, categoryName: categoryName(for: vendor.categoryID), currencyCode: profile.currencyCode)
                        }
                    }
                }
            }

            Section("Jadwal pembayaran") {
                if payments.isEmpty {
                    Text("Belum ada jadwal pembayaran.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(payments) { payment in
                        PaymentRow(
                            profile: profile,
                            payment: payment,
                            categoryName: categoryName(for: payment.categoryID),
                            vendorName: vendors.first(where: { $0.id == payment.vendorID })?.name,
                            transactions: transactions,
                            categories: categories
                        )
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 72)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
    }

    private var activeVendors: [Vendor] {
        vendors.filter { !$0.isArchived }
    }

    private var unpaidTotal: Int {
        FinanceCalculator.unpaidPaymentTotal(payments: payments, transactions: transactions)
    }

    private var dueSoonCount: Int {
        payments.filter { payment in
            let days = FinanceCalculator.daysUntil(payment.dueDate)
            return FinanceCalculator.status(payment: payment, transactions: transactions) != .paid && days >= 0 && days <= 14
        }.count
    }

    private func categoryName(for id: UUID?) -> String? {
        guard let id else { return nil }
        return categories.first(where: { $0.id == id })?.name
    }
}

struct VendorRow: View {
    let vendor: Vendor
    let categoryName: String?
    let currencyCode: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.crop.rectangle")
                .foregroundStyle(AppTheme.sage)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(vendor.name)
                    .font(.subheadline.weight(.semibold))
                Text([categoryName, vendor.packageName].compactMap { value in
                    guard let value, !value.isEmpty else { return nil }
                    return value
                }.joined(separator: " • "))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if vendor.agreedAmount > 0 {
                Text(AppFormatters.currency(vendor.agreedAmount, code: currencyCode))
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(.vertical, 3)
    }
}

struct VendorDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let profile: WeddingProfile
    @Bindable var vendor: Vendor

    @Query(sort: \PaymentSchedule.dueDate, order: .forward) private var allPayments: [PaymentSchedule]
    @Query(sort: \WeddingTransaction.date, order: .reverse) private var allTransactions: [WeddingTransaction]
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    @State private var errorMessage: String?

    var body: some View {
        List {
            Section("Vendor") {
                TextField("Nama", text: $vendor.name)
                TextField("Contact", text: $vendor.contactName)
                TextField("Phone / WhatsApp", text: $vendor.phone)
                TextField("Instagram", text: $vendor.instagram)
                TextField("Paket", text: $vendor.packageName)
                TextField("Catatan", text: $vendor.notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                Toggle("Arsipkan", isOn: $vendor.isArchived)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section("Jadwal pembayaran") {
                let vendorPayments = allPayments.filter { $0.vendorID == vendor.id }
                if vendorPayments.isEmpty {
                    Text("Belum ada jadwal pembayaran untuk vendor ini.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vendorPayments) { payment in
                        PaymentRow(
                            profile: profile,
                            payment: payment,
                            categoryName: categories.first(where: { $0.id == payment.categoryID })?.name,
                            vendorName: vendor.name,
                            transactions: allTransactions,
                            categories: categories
                        )
                    }
                }
            }

            Section("Pengeluaran") {
                let vendorTransactions = allTransactions.filter { $0.vendorID == vendor.id }
                if vendorTransactions.isEmpty {
                    Text("Belum ada pengeluaran untuk vendor ini.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vendorTransactions) { transaction in
                        TransactionRow(transaction: transaction, categories: categories, budgetItems: [], vendors: [vendor], currencyCode: profile.currencyCode)
                    }
                }
            }
        }
        .navigationTitle(vendor.name)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    save()
                } label: {
                    Image(systemName: "checkmark.circle")
                }
                .accessibilityLabel("Simpan vendor")
            }
        }
    }

    private func save() {
        do {
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = "Gagal menyimpan vendor: \(error.localizedDescription)"
        }
    }
}

struct PaymentRow: View {
    @Environment(\.modelContext) private var modelContext

    let profile: WeddingProfile
    @Bindable var payment: PaymentSchedule
    let categoryName: String?
    let vendorName: String?
    let transactions: [WeddingTransaction]
    let categories: [WeddingCategory]

    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(payment.title)
                        .font(.subheadline.weight(.semibold))
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(isOverdue ? .red : .secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(AppFormatters.currency(payment.amountDue, code: profile.currencyCode))
                        .font(.subheadline.weight(.semibold))
                    Text(status.label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(status == .paid ? AppTheme.sage : AppTheme.rose)
                }
            }

            if status != .paid {
                Button {
                    markPaid()
                } label: {
                    Label("Tandai lunas", systemImage: "checkmark.circle")
                }
                .buttonStyle(.bordered)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }

    private var status: PaymentStatus {
        FinanceCalculator.status(payment: payment, transactions: transactions)
    }

    private var paidTotal: Int {
        FinanceCalculator.paidTotal(payment: payment, transactions: transactions)
    }

    private var isOverdue: Bool {
        status != .paid && payment.dueDate.startOfDay < Date().startOfDay
    }

    private var detail: String {
        [vendorName, categoryName, AppFormatters.shortDate(payment.dueDate)]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }

    private func markPaid() {
        guard let categoryID = payment.categoryID ?? categories.first(where: { !$0.isArchived })?.id else {
            errorMessage = "Tambahkan kategori biaya dulu sebelum menandai pembayaran lunas."
            return
        }
        let remaining = max(0, payment.amountDue - paidTotal)
        guard remaining > 0 else {
            payment.status = .paid
            ReminderService.cancelPayment(id: payment.id)
            do {
                try modelContext.save()
                errorMessage = nil
            } catch {
                errorMessage = "Gagal menyimpan pembayaran: \(error.localizedDescription)"
            }
            return
        }

        let transaction = WeddingTransaction(
            date: Date(),
            title: "Bayar \(payment.title)",
            amount: remaining,
            categoryID: categoryID,
            budgetItemID: payment.budgetItemID,
            vendorID: payment.vendorID,
            paymentScheduleID: payment.id,
            kind: .payment,
            notes: "Ditandai lunas dari jadwal pembayaran."
        )
        modelContext.insert(transaction)
        payment.status = .paid
        ReminderService.cancelPayment(id: payment.id)
        do {
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = "Gagal menyimpan pembayaran: \(error.localizedDescription)"
        }
    }
}
