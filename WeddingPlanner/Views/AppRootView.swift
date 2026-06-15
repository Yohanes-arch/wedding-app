import SwiftData
import SwiftUI

struct AppRootView: View {
    @Query(sort: \WeddingProfile.createdAt, order: .forward) private var profiles: [WeddingProfile]
    @State private var isLoading = true

    var body: some View {
        Group {
            if isLoading {
                LoadingView()
            } else if let profile = profiles.first {
                MainTabView(profile: profile)
            } else {
                OnboardingView()
            }
        }
        .tint(AppTheme.sage)
        .task {
            try? await Task.sleep(for: .milliseconds(650))
            withAnimation(.easeOut(duration: 0.25)) {
                isLoading = false
            }
        }
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case budget
    case checklist
    case vendors

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: "Home"
        case .budget: "Biaya"
        case .checklist: "Checklist"
        case .vendors: "Vendor"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .budget: "chart.pie"
        case .checklist: "checklist"
        case .vendors: "person.text.rectangle"
        }
    }
}

enum QuickAddDestination: String, Identifiable {
    case menu
    case expense
    case payment
    case checklist
    case vendor
    case category

    var id: String { rawValue }
}

struct MainTabView: View {
    let profile: WeddingProfile
    @State private var selectedTab: AppTab = .home
    @State private var quickAddDestination: QuickAddDestination?
    @State private var showingProfileSidebar = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                tabShell(.home) {
                    HomeView(profile: profile)
                }
                .tag(AppTab.home)

                tabShell(.budget) {
                    BudgetView(profile: profile)
                }
                .tag(AppTab.budget)

                tabShell(.checklist) {
                    ChecklistView(profile: profile)
                }
                .tag(AppTab.checklist)

                tabShell(.vendors) {
                    VendorsView(profile: profile)
                }
                .tag(AppTab.vendors)
            }

            DropletAddButton {
                quickAddDestination = .menu
            }
            .padding(.bottom, 24)

            if showingProfileSidebar {
                ProfileSidebarOverlay(profile: profile, isPresented: $showingProfileSidebar)
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .sheet(item: $quickAddDestination) { destination in
            QuickAddSheet(destination: $quickAddDestination, initialDestination: destination, profile: profile)
        }
    }

    private func tabShell<Content: View>(_ tab: AppTab, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationTitle(tab.title)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            withAnimation(.snappy(duration: 0.28)) {
                                showingProfileSidebar = true
                            }
                        } label: {
                            Image(systemName: "person.crop.circle")
                        }
                        .accessibilityLabel("Profile")
                    }
                }
        }
        .tabItem {
            Label(tab.title, systemImage: tab.systemImage)
        }
    }
}

struct LoadingView: View {
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(AppTheme.sage.opacity(0.14))
                        .frame(width: 78, height: 78)
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(AppTheme.sage)
                }
                VStack(spacing: 6) {
                    Text("Wedding Planner")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.ink)
                    Text("Menyiapkan ringkasan pernikahan")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ProgressView()
                    .tint(AppTheme.sage)
                    .padding(.top, 4)
            }
        }
    }
}

struct DropletAddButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background {
                    DropletShape()
                        .fill(AppTheme.sage)
                        .shadow(color: .black.opacity(0.2), radius: 12, y: 5)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add")
    }
}

struct DropletShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width, rect.height) * 0.48
        let center = CGPoint(x: rect.midX, y: rect.midY - rect.height * 0.04)
        path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        path.move(to: CGPoint(x: rect.midX - rect.width * 0.16, y: rect.midY + rect.height * 0.27))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX + rect.width * 0.16, y: rect.midY + rect.height * 0.27),
            control: CGPoint(x: rect.midX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}
