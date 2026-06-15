import Foundation
import SwiftData

enum WeddingDefaults {
    static var weddingDate: Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(identifier: "Asia/Jakarta")
        components.year = 2026
        components.month = 12
        components.day = 12
        components.hour = 9
        return components.date ?? Date()
    }
}

enum TransactionKind: String, CaseIterable, Codable, Identifiable {
    case expense
    case payment

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: "Pengeluaran"
        case .payment: "Pembayaran"
        }
    }
}

enum PaymentStatus: String, CaseIterable, Codable, Identifiable {
    case pending
    case partial
    case paid

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pending: "Menunggu"
        case .partial: "Sebagian"
        case .paid: "Lunas"
        }
    }
}

enum ChecklistStatus: String, CaseIterable, Codable, Identifiable {
    case todo
    case inProgress
    case done

    var id: String { rawValue }

    var label: String {
        switch self {
        case .todo: "Todo"
        case .inProgress: "Diproses"
        case .done: "Selesai"
        }
    }
}

enum ChecklistPriority: String, CaseIterable, Codable, Identifiable {
    case low
    case normal
    case high

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: "Low"
        case .normal: "Normal"
        case .high: "High"
        }
    }
}

enum CostItemStatus: String, CaseIterable, Codable, Identifiable {
    case notSearched
    case estimate
    case quote
    case deal

    var id: String { rawValue }

    var label: String {
        switch self {
        case .notSearched: "Belum dicari"
        case .estimate: "Estimasi"
        case .quote: "Quote"
        case .deal: "Deal"
        }
    }
}

enum ReminderPreference: String, CaseIterable, Codable, Identifiable {
    case none
    case onDueDate
    case oneDayBefore
    case threeDaysBefore

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "No reminder"
        case .onDueDate: "On due date"
        case .oneDayBefore: "1 day before"
        case .threeDaysBefore: "3 days before"
        }
    }

    var daysBeforeDueDate: Int? {
        switch self {
        case .none: nil
        case .onDueDate: 0
        case .oneDayBefore: 1
        case .threeDaysBefore: 3
        }
    }
}

@Model
final class WeddingProfile: Identifiable {
    @Attribute(.unique) var id: UUID
    var brideName: String
    var groomName: String
    var weddingDate: Date
    var city: String
    var guestEstimate: Int
    var targetAmount: Int?
    var currencyCode: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        brideName: String,
        groomName: String,
        weddingDate: Date = WeddingDefaults.weddingDate,
        city: String,
        guestEstimate: Int,
        targetAmount: Int? = nil,
        currencyCode: String = "IDR",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.brideName = brideName
        self.groomName = groomName
        self.weddingDate = weddingDate
        self.city = city
        self.guestEstimate = guestEstimate
        self.targetAmount = targetAmount
        self.currencyCode = currencyCode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model
final class WeddingCategory: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var icon: String
    var colorHex: String
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "folder",
        colorHex: String = "#7D9A83",
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

@Model
final class BudgetItem: Identifiable {
    @Attribute(.unique) var id: UUID
    var categoryID: UUID
    var name: String
    var plannedAmount: Int
    var costStatusRawValue: String?
    var notes: String
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date

    var estimatedAmount: Int {
        get { plannedAmount }
        set { plannedAmount = newValue }
    }

    var costStatus: CostItemStatus {
        get {
            if let costStatusRawValue, let status = CostItemStatus(rawValue: costStatusRawValue) {
                return status
            }
            return plannedAmount > 0 ? .estimate : .notSearched
        }
        set { costStatusRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        categoryID: UUID,
        name: String,
        plannedAmount: Int = 0,
        costStatus: CostItemStatus? = nil,
        notes: String = "",
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.categoryID = categoryID
        self.name = name
        self.plannedAmount = plannedAmount
        self.costStatusRawValue = costStatus?.rawValue
        self.notes = notes
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

@Model
final class WeddingTransaction: Identifiable {
    @Attribute(.unique) var id: UUID
    var date: Date
    var title: String
    var amount: Int
    var categoryID: UUID
    var budgetItemID: UUID?
    var vendorID: UUID?
    var paymentScheduleID: UUID?
    var receiptAttachmentID: UUID?
    var kindRawValue: String
    var notes: String
    var createdAt: Date

    var kind: TransactionKind {
        get { TransactionKind(rawValue: kindRawValue) ?? .expense }
        set { kindRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        title: String,
        amount: Int,
        categoryID: UUID,
        budgetItemID: UUID? = nil,
        vendorID: UUID? = nil,
        paymentScheduleID: UUID? = nil,
        receiptAttachmentID: UUID? = nil,
        kind: TransactionKind = .expense,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.amount = amount
        self.categoryID = categoryID
        self.budgetItemID = budgetItemID
        self.vendorID = vendorID
        self.paymentScheduleID = paymentScheduleID
        self.receiptAttachmentID = receiptAttachmentID
        self.kindRawValue = kind.rawValue
        self.notes = notes
        self.createdAt = createdAt
    }
}

@Model
final class Vendor: Identifiable {
    @Attribute(.unique) var id: UUID
    var name: String
    var categoryID: UUID?
    var contactName: String
    var phone: String
    var instagram: String
    var packageName: String
    var agreedAmount: Int
    var notes: String
    var isArchived: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        categoryID: UUID? = nil,
        contactName: String = "",
        phone: String = "",
        instagram: String = "",
        packageName: String = "",
        agreedAmount: Int = 0,
        notes: String = "",
        isArchived: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.categoryID = categoryID
        self.contactName = contactName
        self.phone = phone
        self.instagram = instagram
        self.packageName = packageName
        self.agreedAmount = agreedAmount
        self.notes = notes
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

@Model
final class PaymentSchedule: Identifiable {
    @Attribute(.unique) var id: UUID
    var vendorID: UUID?
    var categoryID: UUID?
    var budgetItemID: UUID?
    var title: String
    var dueDate: Date
    var amountDue: Int
    var statusRawValue: String
    var reminderRawValue: String
    var notes: String
    var createdAt: Date

    var status: PaymentStatus {
        get { PaymentStatus(rawValue: statusRawValue) ?? .pending }
        set { statusRawValue = newValue.rawValue }
    }

    var reminder: ReminderPreference {
        get { ReminderPreference(rawValue: reminderRawValue) ?? .none }
        set { reminderRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        vendorID: UUID? = nil,
        categoryID: UUID? = nil,
        budgetItemID: UUID? = nil,
        title: String,
        dueDate: Date,
        amountDue: Int,
        status: PaymentStatus = .pending,
        reminder: ReminderPreference = .none,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.vendorID = vendorID
        self.categoryID = categoryID
        self.budgetItemID = budgetItemID
        self.title = title
        self.dueDate = dueDate
        self.amountDue = amountDue
        self.statusRawValue = status.rawValue
        self.reminderRawValue = reminder.rawValue
        self.notes = notes
        self.createdAt = createdAt
    }
}

@Model
final class ChecklistItem: Identifiable {
    @Attribute(.unique) var id: UUID
    var categoryID: UUID?
    var title: String
    var deadline: Date
    var statusRawValue: String
    var priorityRawValue: String
    var reminderRawValue: String
    var notes: String
    var createdAt: Date

    var status: ChecklistStatus {
        get { ChecklistStatus(rawValue: statusRawValue) ?? .todo }
        set { statusRawValue = newValue.rawValue }
    }

    var priority: ChecklistPriority {
        get { ChecklistPriority(rawValue: priorityRawValue) ?? .normal }
        set { priorityRawValue = newValue.rawValue }
    }

    var reminder: ReminderPreference {
        get { ReminderPreference(rawValue: reminderRawValue) ?? .none }
        set { reminderRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        categoryID: UUID? = nil,
        title: String,
        deadline: Date,
        status: ChecklistStatus = .todo,
        priority: ChecklistPriority = .normal,
        reminder: ReminderPreference = .none,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.categoryID = categoryID
        self.title = title
        self.deadline = deadline
        self.statusRawValue = status.rawValue
        self.priorityRawValue = priority.rawValue
        self.reminderRawValue = reminder.rawValue
        self.notes = notes
        self.createdAt = createdAt
    }
}

@Model
final class ReceiptAttachment: Identifiable {
    @Attribute(.unique) var id: UUID
    var transactionID: UUID?
    var filename: String
    var originalFilename: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        transactionID: UUID? = nil,
        filename: String,
        originalFilename: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.transactionID = transactionID
        self.filename = filename
        self.originalFilename = originalFilename
        self.createdAt = createdAt
    }
}
