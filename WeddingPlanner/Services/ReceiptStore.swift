import Foundation

enum ReceiptStore {
    static func save(data: Data, transactionID: UUID) throws -> ReceiptAttachment {
        let directory = try receiptsDirectory()
        let filename = "\(transactionID.uuidString).jpg"
        let url = directory.appending(path: filename)
        try data.write(to: url, options: [.atomic])
        return ReceiptAttachment(transactionID: transactionID, filename: filename, originalFilename: filename)
    }

    static func url(for attachment: ReceiptAttachment) throws -> URL {
        try receiptsDirectory().appending(path: attachment.filename)
    }

    static func delete(_ attachment: ReceiptAttachment) throws {
        let directory = try receiptsDirectory(createIfNeeded: false)
        let url = directory.appending(path: attachment.filename)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    private static func receiptsDirectory(createIfNeeded: Bool = true) throws -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appending(path: "Receipts", directoryHint: .isDirectory)
        if createIfNeeded && !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}
