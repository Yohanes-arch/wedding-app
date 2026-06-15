import Foundation
import UIKit

enum ExportService {
    static func makeCSV(
        profile: WeddingProfile,
        categories: [WeddingCategory],
        budgetItems: [BudgetItem],
        transactions: [WeddingTransaction],
        vendors: [Vendor],
        payments: [PaymentSchedule]
    ) throws -> URL {
        var lines: [String] = []
        lines.append("Wedding Planner Export")
        lines.append(csvRow(["Couple", "\(profile.groomName) & \(profile.brideName)"]))
        lines.append(csvRow(["Date", AppFormatters.csvDate(profile.weddingDate)]))
        lines.append(csvRow(["City", profile.city]))
        lines.append(csvRow(["Target Total Biaya", profile.targetAmount.map(String.init) ?? ""]))
        lines.append("")

        lines.append("Kategori")
        lines.append(csvRow(["id", "name", "archived", "sortOrder"]))
        for category in categories.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            lines.append(csvRow([category.id.uuidString, category.name, "\(category.isArchived)", "\(category.sortOrder)"]))
        }
        lines.append("")

        lines.append("Rincian Biaya")
        lines.append(csvRow(["id", "category", "name", "estimatedAmount", "costStatus", "archived"]))
        for item in budgetItems.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            lines.append(csvRow([item.id.uuidString, name(for: item.categoryID, categories: categories), item.name, "\(item.estimatedAmount)", item.costStatus.label, "\(item.isArchived)"]))
        }
        lines.append("")

        lines.append("Pengeluaran")
        lines.append(csvRow(["id", "date", "kind", "category", "rincianBiaya", "vendor", "title", "amount", "notes"]))
        for transaction in transactions.sorted(by: { $0.date > $1.date }) {
            lines.append(csvRow([
                transaction.id.uuidString,
                AppFormatters.csvDate(transaction.date),
                transaction.kind.label,
                name(for: transaction.categoryID, categories: categories),
                budgetItems.first(where: { $0.id == transaction.budgetItemID })?.name ?? "",
                vendors.first(where: { $0.id == transaction.vendorID })?.name ?? "",
                transaction.title,
                "\(transaction.amount)",
                transaction.notes
            ]))
        }
        lines.append("")

        lines.append("Vendor")
        lines.append(csvRow(["id", "category", "name", "contact", "phone", "instagram", "package", "nilaiDeal", "notes"]))
        for vendor in vendors.sorted(by: { $0.name < $1.name }) {
            lines.append(csvRow([
                vendor.id.uuidString,
                vendor.categoryID.map { name(for: $0, categories: categories) } ?? "",
                vendor.name,
                vendor.contactName,
                vendor.phone,
                vendor.instagram,
                vendor.packageName,
                "\(vendor.agreedAmount)",
                vendor.notes
            ]))
        }
        lines.append("")

        lines.append("Jadwal Pembayaran")
        lines.append(csvRow(["id", "dueDate", "title", "category", "vendor", "amountDue", "status", "notes"]))
        for payment in payments.sorted(by: { $0.dueDate < $1.dueDate }) {
            lines.append(csvRow([
                payment.id.uuidString,
                AppFormatters.csvDate(payment.dueDate),
                payment.title,
                payment.categoryID.map { name(for: $0, categories: categories) } ?? "",
                vendors.first(where: { $0.id == payment.vendorID })?.name ?? "",
                "\(payment.amountDue)",
                FinanceCalculator.status(payment: payment, transactions: transactions).label,
                payment.notes
            ]))
        }

        let url = temporaryURL(filename: "wedding-planner-export.csv")
        try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    static func makePDF(
        profile: WeddingProfile,
        categories: [WeddingCategory],
        budgetItems: [BudgetItem],
        transactions: [WeddingTransaction],
        vendors: [Vendor],
        payments: [PaymentSchedule]
    ) throws -> URL {
        let url = temporaryURL(filename: "wedding-planner-summary.pdf")
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        try renderer.writePDF(to: url) { context in
            context.beginPage()
            var y: CGFloat = 48

            draw("Ringkasan Wedding Planner", at: &y, font: .boldSystemFont(ofSize: 24))
            draw("\(profile.groomName) & \(profile.brideName)", at: &y, font: .systemFont(ofSize: 16))
            draw("\(AppFormatters.shortDate(profile.weddingDate)) • \(profile.city)", at: &y, font: .systemFont(ofSize: 12), color: .darkGray)
            y += 18

            let estimated = FinanceCalculator.estimatedTotal(items: budgetItems)
            let spent = FinanceCalculator.spentTotal(transactions: transactions)
            let unpaid = FinanceCalculator.unpaidPaymentTotal(payments: payments, transactions: transactions)
            draw("Ringkasan Biaya", at: &y, font: .boldSystemFont(ofSize: 18))
            if let targetAmount = profile.targetAmount, targetAmount > 0 {
                draw("Target total: \(AppFormatters.currency(targetAmount, code: profile.currencyCode))", at: &y)
                draw("Sisa target: \(AppFormatters.currency(targetAmount - spent, code: profile.currencyCode))", at: &y)
            }
            draw("Estimasi: \(AppFormatters.currency(estimated, code: profile.currencyCode))", at: &y)
            draw("Keluar: \(AppFormatters.currency(spent, code: profile.currencyCode))", at: &y)
            draw("Tagihan belum dibayar: \(AppFormatters.currency(unpaid, code: profile.currencyCode))", at: &y)
            y += 12

            draw("Breakdown Kategori", at: &y, font: .boldSystemFont(ofSize: 18))
            for category in categories.filter({ !$0.isArchived }).sorted(by: { $0.sortOrder < $1.sortOrder }) {
                let estimated = FinanceCalculator.estimatedTotal(category: category, items: budgetItems)
                let spent = FinanceCalculator.spentTotal(category: category, transactions: transactions)
                let estimateText = estimated > 0 ? " / estimasi \(AppFormatters.currency(estimated, code: profile.currencyCode))" : ""
                draw("\(category.name): keluar \(AppFormatters.currency(spent, code: profile.currencyCode))\(estimateText)", at: &y)
                if y > 760 {
                    context.beginPage()
                    y = 48
                }
            }
            y += 12

            draw("Tagihan Belum Dibayar", at: &y, font: .boldSystemFont(ofSize: 18))
            for payment in payments.sorted(by: { $0.dueDate < $1.dueDate }) where FinanceCalculator.status(payment: payment, transactions: transactions) != .paid {
                draw("\(AppFormatters.shortDate(payment.dueDate)) • \(payment.title) • \(AppFormatters.currency(payment.amountDue, code: profile.currencyCode))", at: &y)
                if y > 760 {
                    context.beginPage()
                    y = 48
                }
            }

            y += 12
            draw("Pengeluaran Terbaru", at: &y, font: .boldSystemFont(ofSize: 18))
            for transaction in transactions.sorted(by: { $0.date > $1.date }).prefix(10) {
                draw("\(AppFormatters.shortDate(transaction.date)) • \(transaction.title) • \(AppFormatters.currency(transaction.amount, code: profile.currencyCode))", at: &y)
                if y > 760 {
                    context.beginPage()
                    y = 48
                }
            }
        }
        return url
    }

    private static func temporaryURL(filename: String) -> URL {
        FileManager.default.temporaryDirectory.appending(path: filename)
    }

    private static func name(for categoryID: UUID, categories: [WeddingCategory]) -> String {
        categories.first(where: { $0.id == categoryID })?.name ?? ""
    }

    private static func csvRow(_ columns: [String]) -> String {
        columns.map { value in
            let escaped = spreadsheetSafeValue(value).replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        .joined(separator: ",")
    }

    private static func spreadsheetSafeValue(_ value: String) -> String {
        let trimmedLeading = value.drop { character in
            character == " " || character == "\t" || character == "\r" || character == "\n"
        }
        guard let first = trimmedLeading.first else { return value }
        if first == "=" || first == "+" || first == "-" || first == "@" {
            return "'\(value)"
        }
        return value
    }

    private static func draw(_ text: String, at y: inout CGFloat, font: UIFont = .systemFont(ofSize: 12), color: UIColor = .black) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let rect = CGRect(x: 48, y: y, width: 499, height: 28)
        text.draw(in: rect, withAttributes: attributes)
        y += font.lineHeight + 6
    }
}
