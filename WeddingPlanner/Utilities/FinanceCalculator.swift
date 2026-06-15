import Foundation

enum FinanceCalculator {
    static func estimatedTotal(items: [BudgetItem]) -> Int {
        items.filter { !$0.isArchived }.reduce(0) { $0 + $1.estimatedAmount }
    }

    static func plannedTotal(items: [BudgetItem]) -> Int {
        estimatedTotal(items: items)
    }

    static func spentTotal(transactions: [WeddingTransaction]) -> Int {
        transactions.reduce(0) { $0 + $1.amount }
    }

    static func estimatedTotal(category: WeddingCategory, items: [BudgetItem]) -> Int {
        items
            .filter { $0.categoryID == category.id && !$0.isArchived }
            .reduce(0) { $0 + $1.estimatedAmount }
    }

    static func plannedTotal(category: WeddingCategory, items: [BudgetItem]) -> Int {
        estimatedTotal(category: category, items: items)
    }

    static func spentTotal(category: WeddingCategory, transactions: [WeddingTransaction]) -> Int {
        transactions
            .filter { $0.categoryID == category.id }
            .reduce(0) { $0 + $1.amount }
    }

    static func unpaidPaymentTotal(payments: [PaymentSchedule], transactions: [WeddingTransaction]) -> Int {
        payments.reduce(0) { total, payment in
            let paid = paidTotal(payment: payment, transactions: transactions)
            return total + max(0, payment.amountDue - paid)
        }
    }

    static func targetRemaining(profile: WeddingProfile, transactions: [WeddingTransaction]) -> Int? {
        guard let targetAmount = profile.targetAmount, targetAmount > 0 else { return nil }
        return targetAmount - spentTotal(transactions: transactions)
    }

    static func paidTotal(payment: PaymentSchedule, transactions: [WeddingTransaction]) -> Int {
        transactions
            .filter { $0.paymentScheduleID == payment.id }
            .reduce(0) { $0 + $1.amount }
    }

    static func status(payment: PaymentSchedule, transactions: [WeddingTransaction]) -> PaymentStatus {
        let paid = paidTotal(payment: payment, transactions: transactions)
        if paid >= payment.amountDue {
            return .paid
        }
        if paid > 0 {
            return .partial
        }
        return payment.status
    }

    static func daysUntil(_ date: Date) -> Int {
        Calendar.current.dateComponents([.day], from: Date().startOfDay, to: date.startOfDay).day ?? 0
    }
}
