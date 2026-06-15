import SwiftData
import SwiftUI

struct ChecklistView: View {
    @Environment(\.modelContext) private var modelContext
    let profile: WeddingProfile

    @Query(sort: \ChecklistItem.deadline, order: .forward) private var checklistItems: [ChecklistItem]
    @Query(sort: \WeddingCategory.sortOrder, order: .forward) private var categories: [WeddingCategory]

    @State private var priorityFilter: ChecklistPriorityFilter = .all
    @State private var statusFilter: ChecklistStatus?
    @State private var dateFilter: ChecklistDateFilter = .all
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                Picker("Prioritas", selection: $priorityFilter) {
                    ForEach(ChecklistPriorityFilter.allCases) { filter in
                        Text(filter.label).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Status", selection: $statusFilter) {
                    Text("All").tag(ChecklistStatus?.none)
                    ForEach(ChecklistStatus.allCases) { status in
                        Text(status.label).tag(Optional(status))
                    }
                }
                .pickerStyle(.segmented)

                Picker("Tanggal", selection: $dateFilter) {
                    ForEach(ChecklistDateFilter.allCases) { filter in
                        Text(filter.label).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 12) {
                    MetricView(title: "Tampil", value: "\(filteredItems.count)", tint: AppTheme.ink)
                    MetricView(title: "Selesai", value: "\(filteredItems.filter { $0.status == .done }.count)", tint: AppTheme.sage)
                    MetricView(title: "Terlambat", value: "\(overdueCount)", tint: overdueCount == 0 ? AppTheme.sage : .red)
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Checklist") {
                if filteredItems.isEmpty {
                    Text("Belum ada checklist.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredItems) { item in
                        ChecklistRow(item: item, categoryName: categoryName(for: item.categoryID)) {
                            toggle(item)
                        }
                        .swipeActions(allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                delete(item)
                            } label: {
                                Label("Hapus", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 72)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .alert("Checklist gagal disimpan", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var filteredItems: [ChecklistItem] {
        checklistItems.filter { item in
            priorityFilter.matches(item) &&
                (statusFilter == nil || item.status == statusFilter) &&
                dateFilter.matches(item)
        }
    }

    private var overdueCount: Int {
        filteredItems.filter { $0.status != .done && $0.deadline.startOfDay < Date().startOfDay }.count
    }

    private func categoryName(for id: UUID?) -> String? {
        guard let id else { return nil }
        return categories.first(where: { $0.id == id })?.name
    }

    private func toggle(_ item: ChecklistItem) {
        if item.status == .done {
            item.status = .todo
            Task { await ReminderService.schedule(checklistItem: item) }
        } else {
            item.status = .done
            ReminderService.cancelChecklist(id: item.id)
        }
        do {
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ item: ChecklistItem) {
        ReminderService.cancelChecklist(id: item.id)
        modelContext.delete(item)
        do {
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum ChecklistPriorityFilter: String, CaseIterable, Identifiable {
    case all
    case high
    case normal
    case low

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .high: "High"
        case .normal: "Normal"
        case .low: "Low"
        }
    }

    func matches(_ item: ChecklistItem) -> Bool {
        switch self {
        case .all: true
        case .high: item.priority == .high
        case .normal: item.priority == .normal
        case .low: item.priority == .low
        }
    }
}

enum ChecklistDateFilter: String, CaseIterable, Identifiable {
    case all
    case overdue
    case thisWeek
    case thisMonth

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "Semua"
        case .overdue: "Terlambat"
        case .thisWeek: "Minggu ini"
        case .thisMonth: "Bulan ini"
        }
    }

    func matches(_ item: ChecklistItem) -> Bool {
        let calendar = Calendar.current
        let today = Date().startOfDay
        let deadline = item.deadline.startOfDay

        switch self {
        case .all:
            return true
        case .overdue:
            return item.status != .done && deadline < today
        case .thisWeek:
            guard let weekEnd = calendar.date(byAdding: .day, value: 7, to: today) else { return false }
            return deadline >= today && deadline <= weekEnd
        case .thisMonth:
            return calendar.isDate(deadline, equalTo: today, toGranularity: .month) &&
                calendar.isDate(deadline, equalTo: today, toGranularity: .year)
        }
    }
}

struct ChecklistRow: View {
    let item: ChecklistItem
    let categoryName: String?
    let onToggle: () -> Void

    var body: some View {
        Button {
            onToggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: item.status == .done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.status == .done ? AppTheme.sage : .secondary)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .strikethrough(item.status == .done)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(isOverdue ? .red : .secondary)
                }
                Spacer()
                PriorityBadge(priority: item.priority)
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }

    private var detail: String {
        [categoryName, AppFormatters.shortDate(item.deadline), item.status.label]
            .compactMap { $0 }
            .joined(separator: " • ")
    }

    private var isOverdue: Bool {
        item.status != .done && item.deadline.startOfDay < Date().startOfDay
    }
}

struct PriorityBadge: View {
    let priority: ChecklistPriority

    var body: some View {
        Text(priority.label)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }

    private var color: Color {
        switch priority {
        case .low: .secondary
        case .normal: AppTheme.sage
        case .high: .red
        }
    }
}
