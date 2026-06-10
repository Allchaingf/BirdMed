import SwiftUI

enum AppTab: Int, CaseIterable {
    case dashboard, birds, vaccination, calendar, more
    var label: String {
        switch self {
        case .dashboard:  return "Dashboard"
        case .birds:      return "Birds"
        case .vaccination:return "Vaccines"
        case .calendar:   return "Calendar"
        case .more:       return "More"
        }
    }
    var icon: String {
        switch self {
        case .dashboard:  return "house.fill"
        case .birds:      return "pawprint.fill"
        case .vaccination:return "staroflife.fill"
        case .calendar:   return "calendar"
        case .more:       return "ellipsis.circle.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var store: DataStore
    @State private var selectedTab: AppTab = .dashboard

    var body: some View {
        ZStack(alignment: .bottom) {
            // Content
            Group {
                switch selectedTab {
                case .dashboard:   DashboardView()
                case .birds:       BirdGroupsView()
                case .vaccination: VaccinationView()
                case .calendar:    CalendarView()
                case .more:        MoreMenuView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(edges: .bottom)

            // Custom tab bar
            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: AppTab
    @EnvironmentObject var store: DataStore

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                Button {
                    withAnimation(.appSpring) { selectedTab = tab }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if tab == selectedTab {
                                Capsule()
                                    .fill(Color.primaryGreen.opacity(0.15))
                                    .frame(width: 48, height: 32)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: 20, weight: tab == selectedTab ? .bold : .regular))
                                .foregroundColor(tab == selectedTab ? .primaryGreen : .textInactive)
                                .scaleEffect(tab == selectedTab ? 1.1 : 1.0)
                                .animation(.appSpring, value: selectedTab)
                        }
                        Text(tab.label)
                            .font(.system(size: 10, weight: tab == selectedTab ? .semibold : .regular))
                            .foregroundColor(tab == selectedTab ? .primaryGreen : .textInactive)
                    }
                    .frame(maxWidth: .infinity)
                }
                .overlay(alignment: .topTrailing) {
                    if tab == .vaccination && !store.overdueVaccinations.isEmpty {
                        Circle()
                            .fill(Color.statusDanger)
                            .frame(width: 8, height: 8)
                            .offset(x: -8, y: 2)
                    }
                    if tab == .more && !store.pendingAlerts.isEmpty {
                        Circle()
                            .fill(Color.statusRisk)
                            .frame(width: 8, height: 8)
                            .offset(x: -8, y: 2)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 10)
        .padding(.bottom, max(0, keyWindowSafeAreaBottom) + 10)
        .background(
            ZStack {
                Color.cardBg
                    .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: -4)
                Rectangle()
                    .fill(Color.dividerGreen)
                    .frame(height: 1)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        )
    }
}

private var keyWindowSafeAreaBottom: CGFloat {
    UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first?.windows.first(where: { $0.isKeyWindow })?.safeAreaInsets.bottom ?? 0
}

// MARK: - More Menu
struct MoreMenuView: View {
    @EnvironmentObject var store: DataStore
    @State private var navigateTo: String? = nil

    let menuItems: [(String, String, Color, String)] = [
        ("Coops & Housing",     "building.2.fill",        .actionOrange, "coops"),
        ("Medications",         "pills.fill",              .statusDanger, "meds"),
        ("Tasks",               "checklist",               .primaryBlue,  "tasks"),
        ("Alerts",              "bell.badge.fill",         .statusRisk,   "alerts"),
        ("Recommendations",     "lightbulb.fill",          .primaryGreen, "recs"),
        ("Notes & Photos",      "note.text",               .accentCyan,   "notes"),
        ("Reports",             "chart.bar.fill",          .primaryBlue,  "reports"),
        ("Expenses",            "dollarsign.circle.fill",  .actionOrange, "expenses"),
        ("History",             "clock.arrow.circlepath",  .textSecondary,"history"),
        ("Settings",            "gearshape.fill",          .textInactive, "settings"),
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(menuItems, id: \.3) { (title, icon, color, id) in
                        NavigationLink(destination: destinationView(for: id)) {
                            HStack(spacing: 16) {
                                IconBadge(icon: icon, color: color, size: 44)
                                Text(title)
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                if id == "alerts" && !store.pendingAlerts.isEmpty {
                                    Text("\(store.pendingAlerts.count)")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.statusRisk)
                                        .cornerRadius(10)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.textInactive)
                            }
                            .padding(14)
                            .background(Color.cardBg)
                            .cornerRadius(16)
                            .appShadow()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .background(LinearGradient.appBg.ignoresSafeArea())
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(.stack)
    }

    @ViewBuilder
    private func destinationView(for id: String) -> some View {
        switch id {
        case "coops":    CoopsView()
        case "meds":     MedicationsView()
        case "tasks":    TasksView()
        case "alerts":   AlertsView()
        case "recs":     RecommendationsView()
        case "notes":    NotesView()
        case "reports":  ReportsView()
        case "expenses": ExpensesView()
        case "history":  HistoryView()
        case "settings": SettingsView()
        default:         Text("Coming soon")
        }
    }
}
