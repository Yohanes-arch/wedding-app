import SwiftData
import SwiftUI

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var groomName = ""
    @State private var brideName = ""
    @State private var weddingDate = WeddingDefaults.weddingDate
    @State private var city = ""
    @State private var guestEstimateText = "300"
    @State private var targetAmountText = ""
    @State private var templateType: BudgetTemplateType = .batakToba
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Rencana Pernikahan")
                                .font(.largeTitle.bold())
                            Text("Setup sekali, lalu mulai catat biaya, pembayaran vendor, dan checklist wedding.")
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(Color.clear)

                    Section("Wedding profile") {
                        TextField("Nama mempelai pria", text: $groomName)
                            .textContentType(.name)
                        TextField("Nama mempelai wanita", text: $brideName)
                            .textContentType(.name)
                        DatePicker("Tanggal wedding", selection: $weddingDate, displayedComponents: .date)
                        TextField("Kota", text: $city)
                        TextField("Estimasi tamu", text: $guestEstimateText)
                            .keyboardType(.numberPad)
                        AmountField(title: "Target total biaya (opsional)", text: $targetAmountText)
                    }

                    Section("Template") {
                        Picker("Template biaya", selection: $templateType) {
                            ForEach(BudgetTemplateType.allCases) { template in
                                Text(template.title).tag(template)
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Label(templateType.title, systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                            Text(templateType.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Text("Semua kategori dan rincian biaya bisa diedit setelah setup.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let errorMessage {
                        Section {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                        }
                    }

                    Section {
                        Button {
                            saveProfile()
                        } label: {
                            Label("Create wedding planner", systemImage: "heart.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!isValid)
                    }
                    .listRowBackground(Color.clear)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Setup Awal")
        }
    }

    private var isValid: Bool {
        !groomName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !brideName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func saveProfile() {
        let profile = WeddingProfile(
            brideName: brideName.trimmingCharacters(in: .whitespacesAndNewlines),
            groomName: groomName.trimmingCharacters(in: .whitespacesAndNewlines),
            weddingDate: weddingDate,
            city: city.trimmingCharacters(in: .whitespacesAndNewlines),
            guestEstimate: Int(guestEstimateText.filter(\.isNumber)) ?? 0,
            targetAmount: targetAmount,
            currencyCode: "IDR"
        )
        modelContext.insert(profile)
        TemplateSeeder.seedTemplate(templateType, into: modelContext)

        do {
            try modelContext.save()
        } catch {
            errorMessage = "Gagal menyimpan setup: \(error.localizedDescription)"
        }
    }

    private var targetAmount: Int? {
        let amount = AppFormatters.amount(from: targetAmountText)
        return amount > 0 ? amount : nil
    }
}
