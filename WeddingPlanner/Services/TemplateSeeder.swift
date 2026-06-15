import Foundation
import SwiftData

struct BudgetItemTemplate {
    let name: String
    let plannedAmount: Int
}

struct CategoryTemplate {
    let name: String
    let icon: String
    let colorHex: String
    let items: [BudgetItemTemplate]
    let checklist: [String]
}

enum BudgetTemplateType: String, CaseIterable, Identifiable {
    case generalIndonesian
    case batakToba

    var id: String { rawValue }

    var title: String {
        switch self {
        case .generalIndonesian: "General Indonesian"
        case .batakToba: "Batak Toba"
        }
    }

    var subtitle: String {
        switch self {
        case .generalIndonesian:
            "Kategori umum seperti venue, catering, decor, MUA, dokumentasi, keluarga, dan cadangan."
        case .batakToba:
            "Menambahkan sinamot, ulos, marhusip, marhata sinamot, martumpol, pesta adat, gondang, dan kebutuhan adat keluarga."
        }
    }

    var categories: [CategoryTemplate] {
        switch self {
        case .generalIndonesian: IndonesianWeddingTemplate.categories
        case .batakToba: BatakTobaWeddingTemplate.categories
        }
    }
}

enum IndonesianWeddingTemplate {
    static let categories: [CategoryTemplate] = [
        CategoryTemplate(
            name: "Venue / Gedung",
            icon: "building.2",
            colorHex: "#7D9A83",
            items: [
                BudgetItemTemplate(name: "Booking fee", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "DP gedung", plannedAmount: 10_000_000),
                BudgetItemTemplate(name: "Pelunasan gedung", plannedAmount: 25_000_000),
                BudgetItemTemplate(name: "Overtime / deposit", plannedAmount: 3_000_000)
            ],
            checklist: ["Survey gedung", "Konfirmasi kapasitas tamu", "Bayar DP gedung"]
        ),
        CategoryTemplate(
            name: "Catering",
            icon: "fork.knife",
            colorHex: "#C47F68",
            items: [
                BudgetItemTemplate(name: "Paket buffet", plannedAmount: 45_000_000),
                BudgetItemTemplate(name: "Food stall", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Test food", plannedAmount: 1_000_000)
            ],
            checklist: ["Tentukan jumlah porsi", "Jadwalkan test food", "Finalisasi menu"]
        ),
        CategoryTemplate(
            name: "Decor",
            icon: "camera.macro",
            colorHex: "#D39BA6",
            items: [
                BudgetItemTemplate(name: "Paket dekor utama", plannedAmount: 20_000_000),
                BudgetItemTemplate(name: "Bunga", plannedAmount: 3_000_000),
                BudgetItemTemplate(name: "Backdrop", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "Lighting", plannedAmount: 4_000_000)
            ],
            checklist: ["Kunci konsep dekor", "Kirim layout venue", "Finalisasi bunga"]
        ),
        CategoryTemplate(
            name: "MUA & Beauty",
            icon: "sparkles",
            colorHex: "#B67AA0",
            items: [
                BudgetItemTemplate(name: "MUA akad", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "MUA resepsi", plannedAmount: 6_000_000),
                BudgetItemTemplate(name: "Retouch keluarga", plannedAmount: 2_500_000)
            ],
            checklist: ["Booking MUA", "Trial makeup", "Konfirmasi jadwal touch up"]
        ),
        CategoryTemplate(
            name: "Busana",
            icon: "hanger",
            colorHex: "#A98467",
            items: [
                BudgetItemTemplate(name: "Busana pengantin", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Busana keluarga", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Aksesoris", plannedAmount: 2_000_000)
            ],
            checklist: ["Fitting pertama", "Fitting final", "Siapkan aksesoris"]
        ),
        CategoryTemplate(
            name: "Dokumentasi",
            icon: "camera",
            colorHex: "#6D8EA0",
            items: [
                BudgetItemTemplate(name: "Foto wedding", plannedAmount: 10_000_000),
                BudgetItemTemplate(name: "Video wedding", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Same day edit", plannedAmount: 3_000_000)
            ],
            checklist: ["Booking fotografer", "Susun shot list", "Konfirmasi timeline liputan"]
        ),
        CategoryTemplate(
            name: "Undangan",
            icon: "envelope",
            colorHex: "#8F8BB3",
            items: [
                BudgetItemTemplate(name: "Undangan digital", plannedAmount: 1_500_000),
                BudgetItemTemplate(name: "Cetak undangan", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Amplop / label", plannedAmount: 750_000)
            ],
            checklist: ["Finalisasi daftar tamu", "Approve desain undangan", "Kirim undangan"]
        ),
        CategoryTemplate(
            name: "Souvenir & Hampers",
            icon: "gift",
            colorHex: "#B59B5F",
            items: [
                BudgetItemTemplate(name: "Souvenir tamu", plannedAmount: 7_500_000),
                BudgetItemTemplate(name: "Hampers keluarga", plannedAmount: 3_000_000),
                BudgetItemTemplate(name: "Packaging", plannedAmount: 1_000_000)
            ],
            checklist: ["Pilih souvenir", "Approve sample", "Konfirmasi jumlah produksi"]
        ),
        CategoryTemplate(
            name: "Entertainment / MC / Sound",
            icon: "music.mic",
            colorHex: "#8E7D6B",
            items: [
                BudgetItemTemplate(name: "MC", plannedAmount: 3_500_000),
                BudgetItemTemplate(name: "Sound system", plannedAmount: 6_000_000),
                BudgetItemTemplate(name: "Band / singer", plannedAmount: 7_500_000)
            ],
            checklist: ["Booking MC", "Susun rundown", "Kirim playlist"]
        ),
        CategoryTemplate(
            name: "Wedding Organizer / Crew",
            icon: "person.3",
            colorHex: "#709C9C",
            items: [
                BudgetItemTemplate(name: "WO full day", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Crew tambahan", plannedAmount: 3_000_000),
                BudgetItemTemplate(name: "Technical meeting", plannedAmount: 500_000)
            ],
            checklist: ["Booking WO", "Kirim list vendor", "Technical meeting keluarga"]
        ),
        CategoryTemplate(
            name: "Administrasi Nikah",
            icon: "doc.text",
            colorHex: "#657A95",
            items: [
                BudgetItemTemplate(name: "KUA / gereja / catatan sipil", plannedAmount: 1_500_000),
                BudgetItemTemplate(name: "Dokumen legal", plannedAmount: 750_000),
                BudgetItemTemplate(name: "Transport administrasi", plannedAmount: 500_000)
            ],
            checklist: ["Cek dokumen nikah", "Ajukan administrasi", "Konfirmasi jadwal akad"]
        ),
        CategoryTemplate(
            name: "Seserahan / Mahar",
            icon: "shippingbox",
            colorHex: "#C0907A",
            items: [
                BudgetItemTemplate(name: "Mahar", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "Seserahan", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Dekor box seserahan", plannedAmount: 1_500_000)
            ],
            checklist: ["List item seserahan", "Beli mahar", "Packing seserahan"]
        ),
        CategoryTemplate(
            name: "Transport & Accommodation",
            icon: "car",
            colorHex: "#7D8C69",
            items: [
                BudgetItemTemplate(name: "Transport keluarga", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Hotel keluarga", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Parkir / bensin", plannedAmount: 1_000_000)
            ],
            checklist: ["Booking hotel", "Atur transport keluarga", "Bagikan itinerary"]
        ),
        CategoryTemplate(
            name: "Family / Adat",
            icon: "heart.text.square",
            colorHex: "#B87979",
            items: [
                BudgetItemTemplate(name: "Prosesi adat", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Konsumsi keluarga", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Seragam keluarga", plannedAmount: 6_000_000)
            ],
            checklist: ["Bahas prosesi keluarga", "Susun PIC keluarga", "Konfirmasi seragam"]
        ),
        CategoryTemplate(
            name: "Miscellaneous",
            icon: "tray.full",
            colorHex: "#888888",
            items: [
                BudgetItemTemplate(name: "Kebutuhan mendadak", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "ATK / printing", plannedAmount: 1_000_000)
            ],
            checklist: ["Siapkan petty cash", "Catat kebutuhan mendadak"]
        ),
        CategoryTemplate(
            name: "Contingency Fund",
            icon: "shield.lefthalf.filled",
            colorHex: "#5F7566",
            items: [
                BudgetItemTemplate(name: "Dana cadangan", plannedAmount: 15_000_000)
            ],
            checklist: ["Tetapkan batas dana cadangan"]
        )
    ]
}

enum BatakTobaWeddingTemplate {
    static let categories: [CategoryTemplate] = [
        CategoryTemplate(
            name: "Sinamot / Mahar",
            icon: "banknote",
            colorHex: "#B59B5F",
            items: [
                BudgetItemTemplate(name: "Sinamot / tuhor", plannedAmount: 50_000_000),
                BudgetItemTemplate(name: "Mahar gereja / pemberkatan", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "Tanda pengikat keluarga", plannedAmount: 2_000_000)
            ],
            checklist: ["Diskusi awal sinamot", "Finalisasi angka sinamot", "Siapkan penyerahan sinamot"]
        ),
        CategoryTemplate(
            name: "Marhusip & Marhata Sinamot",
            icon: "person.2.wave.2",
            colorHex: "#C0907A",
            items: [
                BudgetItemTemplate(name: "Konsumsi marhusip", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Konsumsi marhata sinamot", plannedAmount: 7_500_000),
                BudgetItemTemplate(name: "Domu-domu / buah / kue", plannedAmount: 1_500_000),
                BudgetItemTemplate(name: "Transport keluarga inti", plannedAmount: 2_000_000)
            ],
            checklist: ["Tentukan utusan keluarga", "Susun agenda marhusip", "Catat kesepakatan marhata sinamot"]
        ),
        CategoryTemplate(
            name: "Martumpol & Gereja",
            icon: "cross",
            colorHex: "#657A95",
            items: [
                BudgetItemTemplate(name: "Administrasi martumpol", plannedAmount: 1_500_000),
                BudgetItemTemplate(name: "Hamuliateon huria saat martumpol", plannedAmount: 2_000_000),
                BudgetItemTemplate(name: "Hamuliateon pemberkatan", plannedAmount: 3_000_000),
                BudgetItemTemplate(name: "Koor gereja / musik gereja", plannedAmount: 2_500_000)
            ],
            checklist: ["Daftar martumpol", "Konfirmasi pendeta dan jadwal", "Siapkan dokumen gereja"]
        ),
        CategoryTemplate(
            name: "Venue / Gedung",
            icon: "building.2",
            colorHex: "#7D9A83",
            items: [
                BudgetItemTemplate(name: "Booking fee gedung", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "DP gedung", plannedAmount: 10_000_000),
                BudgetItemTemplate(name: "Pelunasan gedung", plannedAmount: 30_000_000),
                BudgetItemTemplate(name: "Overtime / cleaning / security", plannedAmount: 4_000_000)
            ],
            checklist: ["Survey gedung", "Cek layout adat dan pelaminan", "Bayar DP gedung"]
        ),
        CategoryTemplate(
            name: "Pesta Adat / Ulaon Unjuk",
            icon: "heart.text.square",
            colorHex: "#B87979",
            items: [
                BudgetItemTemplate(name: "Raja parhata / protokol adat", plannedAmount: 6_000_000),
                BudgetItemTemplate(name: "Gondang / musik adat", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Jambar juhut / pembagian daging", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Dengke / ikan mas adat", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Panandaion / amplop adat keluarga", plannedAmount: 10_000_000)
            ],
            checklist: ["Tentukan raja parhata", "Susun urutan ulaon unjuk", "Konfirmasi kebutuhan jambar dan dengke"]
        ),
        CategoryTemplate(
            name: "Ulos / Songket / Adat Wear",
            icon: "hanger",
            colorHex: "#A98467",
            items: [
                BudgetItemTemplate(name: "Ulos hela", plannedAmount: 2_500_000),
                BudgetItemTemplate(name: "Ulos pansamot", plannedAmount: 2_000_000),
                BudgetItemTemplate(name: "Ulos keluarga", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Songket / sadum / tumtuman", plannedAmount: 6_000_000),
                BudgetItemTemplate(name: "Busana adat pengantin", plannedAmount: 12_000_000)
            ],
            checklist: ["List penerima ulos", "Beli/sewa songket", "Final fitting busana adat"]
        ),
        CategoryTemplate(
            name: "Catering",
            icon: "fork.knife",
            colorHex: "#C47F68",
            items: [
                BudgetItemTemplate(name: "Catering pesta adat", plannedAmount: 55_000_000),
                BudgetItemTemplate(name: "Catering khas Batak", plannedAmount: 15_000_000),
                BudgetItemTemplate(name: "Nasi kotak keluarga / panitia", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "Test food", plannedAmount: 1_000_000)
            ],
            checklist: ["Tentukan jumlah porsi", "Jadwalkan test food", "Finalisasi menu adat"]
        ),
        CategoryTemplate(
            name: "Decor",
            icon: "camera.macro",
            colorHex: "#D39BA6",
            items: [
                BudgetItemTemplate(name: "Paket dekor utama", plannedAmount: 25_000_000),
                BudgetItemTemplate(name: "Pelaminan adat", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Bunga", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Lighting", plannedAmount: 5_000_000)
            ],
            checklist: ["Kunci konsep dekor adat", "Kirim layout gedung", "Finalisasi warna dekor"]
        ),
        CategoryTemplate(
            name: "MUA & Beauty",
            icon: "sparkles",
            colorHex: "#B67AA0",
            items: [
                BudgetItemTemplate(name: "MUA martumpol", plannedAmount: 3_500_000),
                BudgetItemTemplate(name: "MUA pemberkatan", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "MUA pesta adat", plannedAmount: 7_000_000),
                BudgetItemTemplate(name: "Retouch keluarga", plannedAmount: 3_000_000)
            ],
            checklist: ["Booking MUA", "Trial makeup", "Konfirmasi jadwal touch up"]
        ),
        CategoryTemplate(
            name: "Dokumentasi",
            icon: "camera",
            colorHex: "#6D8EA0",
            items: [
                BudgetItemTemplate(name: "Foto dan video martumpol", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Foto wedding", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Video wedding", plannedAmount: 10_000_000),
                BudgetItemTemplate(name: "Same day edit", plannedAmount: 4_000_000)
            ],
            checklist: ["Booking fotografer", "Susun shot list adat", "Konfirmasi timeline liputan"]
        ),
        CategoryTemplate(
            name: "Undangan",
            icon: "envelope",
            colorHex: "#8F8BB3",
            items: [
                BudgetItemTemplate(name: "Undangan digital", plannedAmount: 1_500_000),
                BudgetItemTemplate(name: "Cetak undangan", plannedAmount: 5_000_000),
                BudgetItemTemplate(name: "Label keluarga / marga", plannedAmount: 1_000_000)
            ],
            checklist: ["Finalisasi daftar tamu keluarga", "Approve desain undangan", "Kirim undangan"]
        ),
        CategoryTemplate(
            name: "Souvenir & Hampers",
            icon: "gift",
            colorHex: "#B59B5F",
            items: [
                BudgetItemTemplate(name: "Souvenir tamu", plannedAmount: 8_000_000),
                BudgetItemTemplate(name: "Hampers keluarga", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Packaging", plannedAmount: 1_000_000)
            ],
            checklist: ["Pilih souvenir", "Approve sample", "Konfirmasi jumlah produksi"]
        ),
        CategoryTemplate(
            name: "Transport & Accommodation",
            icon: "car",
            colorHex: "#7D8C69",
            items: [
                BudgetItemTemplate(name: "Transport keluarga", plannedAmount: 6_000_000),
                BudgetItemTemplate(name: "Hotel keluarga luar kota", plannedAmount: 12_000_000),
                BudgetItemTemplate(name: "Parkir / bensin / tol", plannedAmount: 2_000_000)
            ],
            checklist: ["Booking hotel keluarga", "Atur transport keluarga", "Bagikan itinerary"]
        ),
        CategoryTemplate(
            name: "Paulak Une / Maningkir Tangga",
            icon: "house.and.flag",
            colorHex: "#709C9C",
            items: [
                BudgetItemTemplate(name: "Konsumsi paulak une", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Konsumsi maningkir tangga", plannedAmount: 4_000_000),
                BudgetItemTemplate(name: "Bingkisan keluarga", plannedAmount: 2_000_000)
            ],
            checklist: ["Tentukan jadwal paulak une", "Tentukan jadwal maningkir tangga", "Siapkan konsumsi keluarga"]
        ),
        CategoryTemplate(
            name: "Miscellaneous",
            icon: "tray.full",
            colorHex: "#888888",
            items: [
                BudgetItemTemplate(name: "Kebutuhan mendadak", plannedAmount: 7_500_000),
                BudgetItemTemplate(name: "ATK / printing / signage", plannedAmount: 1_500_000)
            ],
            checklist: ["Siapkan petty cash", "Catat kebutuhan mendadak"]
        ),
        CategoryTemplate(
            name: "Contingency Fund",
            icon: "shield.lefthalf.filled",
            colorHex: "#5F7566",
            items: [
                BudgetItemTemplate(name: "Dana cadangan adat dan pesta", plannedAmount: 20_000_000)
            ],
            checklist: ["Tetapkan batas dana cadangan"]
        )
    ]
}

enum TemplateSeeder {
    static func seedTemplate(_ templateType: BudgetTemplateType, into context: ModelContext) {
        seed(categories: templateType.categories, into: context)
    }

    static func seedIndonesianTemplate(into context: ModelContext) {
        seed(categories: IndonesianWeddingTemplate.categories, into: context)
    }

    private static func seed(categories: [CategoryTemplate], into context: ModelContext) {
        let calendar = Calendar.current
        let referenceDate = WeddingDefaults.weddingDate

        for (categoryIndex, template) in categories.enumerated() {
            let category = WeddingCategory(
                name: template.name,
                icon: template.icon,
                colorHex: template.colorHex,
                sortOrder: categoryIndex
            )
            context.insert(category)

            for (itemIndex, item) in template.items.enumerated() {
                context.insert(BudgetItem(
                    categoryID: category.id,
                    name: item.name,
                    plannedAmount: item.plannedAmount,
                    costStatus: item.plannedAmount > 0 ? .estimate : .notSearched,
                    sortOrder: itemIndex
                ))
            }

            for (checklistIndex, title) in template.checklist.enumerated() {
                let weeksBefore = max(2, 24 - categoryIndex - checklistIndex)
                let deadline = calendar.date(byAdding: .weekOfYear, value: -weeksBefore, to: referenceDate) ?? referenceDate
                context.insert(ChecklistItem(
                    categoryID: category.id,
                    title: title,
                    deadline: deadline,
                    priority: checklistIndex == 0 ? .high : .normal,
                    reminder: .threeDaysBefore
                ))
            }
        }
    }
}
