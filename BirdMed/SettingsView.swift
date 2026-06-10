import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appVM: AppViewModel
    @State private var showNotifSettings = false
    @State private var showDataClear = false
    @State private var savedBannerVisible = false
    @State private var farmNameTemp: String = ""
    @State private var notifPermissionStatus: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Farm profile section
                VStack(spacing: 14) {
                    SectionHeader(title: "Farm Profile")
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Color.primaryGreen.opacity(0.15)).frame(width: 56, height: 56)
                            Text("🌾").font(.system(size: 28))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Farm Name")
                                .font(.system(size: 12, weight: .medium)).foregroundColor(.textSecondary)
                            TextField("Farm name", text: $farmNameTemp)
                                .font(.system(size: 16, weight: .semibold)).foregroundColor(.textPrimary)
                                .onAppear { farmNameTemp = appVM.farmName }
                                .onSubmit { appVM.farmName = farmNameTemp }
                        }
                    }
                    .appCard(padding: 14)
                }
                .padding(.horizontal, 16)

                // Theme section
                VStack(spacing: 14) {
                    SectionHeader(title: "Appearance")
                    VStack(spacing: 0) {
                        SettingsRow(icon: "sun.max.fill", iconColor: .actionOrange, label: "App Theme") {
                            Picker("Theme", selection: $appVM.appTheme) {
                                Text("System").tag("system")
                                Text("Light").tag("light")
                                Text("Dark").tag("dark")
                            }
                            .pickerStyle(.menu)
                            .font(.system(size: 14)).foregroundColor(.primaryGreen)
                        }
                    }
                    .background(Color.cardBg).cornerRadius(14).appShadow()
                }
                .padding(.horizontal, 16)

                // Units section
                VStack(spacing: 14) {
                    SectionHeader(title: "Units & Localisation")
                    VStack(spacing: 0) {
                        SettingsRow(icon: "scalemass.fill", iconColor: .primaryBlue, label: "Weight Unit") {
                            Picker("Weight", selection: $appVM.weightUnit) {
                                Text("kg").tag("kg")
                                Text("lbs").tag("lbs")
                            }.pickerStyle(.menu).foregroundColor(.primaryGreen)
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "thermometer.medium", iconColor: .statusDanger, label: "Temperature") {
                            Picker("Temp", selection: $appVM.temperatureUnit) {
                                Text("Celsius (°C)").tag("Celsius")
                                Text("Fahrenheit (°F)").tag("Fahrenheit")
                            }.pickerStyle(.menu).foregroundColor(.primaryGreen)
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "globe", iconColor: .accentCyan, label: "Language") {
                            Picker("Language", selection: $appVM.language) {
                                Text("English").tag("English")
                                Text("Español").tag("Spanish")
                                Text("Français").tag("French")
                                Text("Deutsch").tag("German")
                            }.pickerStyle(.menu).foregroundColor(.primaryGreen)
                        }
                    }
                    .background(Color.cardBg).cornerRadius(14).appShadow()
                }
                .padding(.horizontal, 16)

                // Notifications section
                VStack(spacing: 14) {
                    SectionHeader(title: "Notifications")
                    VStack(spacing: 0) {
                        SettingsRow(icon: "bell.fill", iconColor: .primaryGreen, label: "Daily Care Reminders") {
                            Toggle("", isOn: $appVM.dailyCareNotif)
                                .tint(.primaryGreen)
                                .onChange(of: appVM.dailyCareNotif) { _ in scheduleNotifications() }
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "heart.fill", iconColor: .statusDanger, label: "Health Check Alerts") {
                            Toggle("", isOn: $appVM.healthCheckNotif)
                                .tint(.primaryGreen)
                                .onChange(of: appVM.healthCheckNotif) { _ in scheduleNotifications() }
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "cart.fill", iconColor: .actionOrange, label: "Low Stock Warnings") {
                            Toggle("", isOn: $appVM.lowStockNotif)
                                .tint(.primaryGreen)
                                .onChange(of: appVM.lowStockNotif) { _ in scheduleNotifications() }
                        }
                        Divider().padding(.leading, 52)
                        NavigationLink(destination: NotificationsSettingsView()) {
                            SettingsRowLink(icon: "clock.fill", iconColor: .primaryBlue, label: "Notification Time")
                        }
                    }
                    .background(Color.cardBg).cornerRadius(14).appShadow()

                    if !notifPermissionStatus.isEmpty {
                        Text(notifPermissionStatus)
                            .font(.system(size: 12)).foregroundColor(.textInactive)
                    }
                }
                .padding(.horizontal, 16)

                // Data section
                VStack(spacing: 14) {
                    SectionHeader(title: "Data")
                    VStack(spacing: 0) {
                        Button {
                            exportData()
                        } label: {
                            SettingsRowLink(icon: "square.and.arrow.up", iconColor: .primaryGreen, label: "Export Data")
                        }
                        Divider().padding(.leading, 52)
                        Button { showDataClear = true } label: {
                            HStack(spacing: 14) {
                                IconBadge(icon: "trash.fill", color: .statusDanger, size: 32)
                                Text("Clear All Data")
                                    .font(.system(size: 15)).foregroundColor(.statusDanger)
                                Spacer()
                            }
                            .padding(12)
                        }
                    }
                    .background(Color.cardBg).cornerRadius(14).appShadow()
                }
                .padding(.horizontal, 16)

                // App info
                VStack(spacing: 8) {
                    Text("BirdMed v1.0")
                        .font(.system(size: 13, weight: .medium)).foregroundColor(.textInactive)
                    Text("Veterinary journal for poultry")
                        .font(.system(size: 12)).foregroundColor(.textInactive)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 16)

                Spacer(minLength: 60)
            }
            .padding(.top, 16)
        }
        .background(LinearGradient.appBg.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .onAppear { checkNotifStatus() }
        .overlay(alignment: .top) {
            if savedBannerVisible {
                SavedBanner()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .alert("Clear All Data?", isPresented: $showDataClear) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                clearAllData()
            }
        } message: {
            Text("This will permanently delete all bird groups, records, and history. This cannot be undone.")
        }
    }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                if !granted {
                    notifPermissionStatus = "⚠️ Notifications disabled in Settings"
                    return
                }
                center.removeAllPendingNotificationRequests()
                if appVM.dailyCareNotif { scheduleDailyCare(center) }
                if appVM.healthCheckNotif { scheduleHealthCheck(center) }
                if appVM.lowStockNotif { scheduleLowStock(center) }
                notifPermissionStatus = "✓ Notifications updated"
                showSavedBanner()
            }
        }
    }

    private func scheduleDailyCare(_ center: UNUserNotificationCenter) {
        var comp = DateComponents()
        comp.hour = appVM.notifHour; comp.minute = appVM.notifMinute
        let content = UNMutableNotificationContent()
        content.title = "BirdMed Daily Care"
        content.body = "Time to check your flock! Review today's tasks."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comp, repeats: true)
        center.add(UNNotificationRequest(identifier: "dailyCare", content: content, trigger: trigger))
    }

    private func scheduleHealthCheck(_ center: UNUserNotificationCenter) {
        var comp = DateComponents(); comp.weekday = 2; comp.hour = 9
        let content = UNMutableNotificationContent()
        content.title = "Weekly Health Check"
        content.body = "Don't forget your weekly flock health inspection."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comp, repeats: true)
        center.add(UNNotificationRequest(identifier: "healthCheck", content: content, trigger: trigger))
    }

    private func scheduleLowStock(_ center: UNUserNotificationCenter) {
        var comp = DateComponents(); comp.weekday = 6; comp.hour = 10
        let content = UNMutableNotificationContent()
        content.title = "Check Supply Levels"
        content.body = "Review feed and medicine stock for the week ahead."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comp, repeats: true)
        center.add(UNNotificationRequest(identifier: "lowStock", content: content, trigger: trigger))
    }

    private func checkNotifStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                if settings.authorizationStatus == .denied {
                    notifPermissionStatus = "⚠️ Enable notifications in iOS Settings"
                }
            }
        }
    }

    private func exportData() {
        let store = DataStore.shared
        let txt = """
        BirdMed Data Export — \(Date().formatted(.dateTime.month().day().year()))
        Bird Groups: \(store.birdGroups.count)
        Total Birds: \(store.totalBirds)
        Vaccinations: \(store.vaccinations.count)
        Medications: \(store.medications.count)
        Expenses Total: $\(String(format: "%.2f", store.totalExpenses))
        """
        let av = UIActivityViewController(activityItems: [txt], applicationActivities: nil)
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first(where: { $0.isKeyWindow })?.rootViewController?.present(av, animated: true)
        showSavedBanner()
    }

    private func clearAllData() {
        let keys = ["birdGroups","coops","vaccinations","medications","calendarEvents",
                    "tasks","alerts","notes","expenses","historyRecords","recommendations"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        let store = DataStore.shared
        store.birdGroups = []; store.coops = []; store.vaccinations = []; store.medications = []
        store.calendarEvents = []; store.tasks = []; store.alerts = []; store.notes = []
        store.expenses = []; store.history = []; store.recommendations = []
        showSavedBanner()
    }

    private func showSavedBanner() {
        withAnimation(.appSpring) { savedBannerVisible = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.appSpring) { savedBannerVisible = false }
        }
    }
}

// MARK: - Notifications Settings
struct NotificationsSettingsView: View {
    @EnvironmentObject var appVM: AppViewModel
    @State private var notifTime = Date()
    @State private var saved = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(title: "Notification Schedule")
                    VStack(spacing: 0) {
                        SettingsRow(icon: "bell.fill", iconColor: .primaryGreen, label: "Daily Care") {
                            Toggle("", isOn: $appVM.dailyCareNotif).tint(.primaryGreen)
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "heart.fill", iconColor: .statusDanger, label: "Health Check") {
                            Toggle("", isOn: $appVM.healthCheckNotif).tint(.primaryGreen)
                        }
                        Divider().padding(.leading, 52)
                        SettingsRow(icon: "cart.fill", iconColor: .actionOrange, label: "Low Stock") {
                            Toggle("", isOn: $appVM.lowStockNotif).tint(.primaryGreen)
                        }
                    }
                    .background(Color.cardBg).cornerRadius(14).appShadow()
                }
                .padding(.horizontal, 16)

                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(title: "Daily Notification Time")
                    VStack(spacing: 12) {
                        DatePicker("Time", selection: Binding(
                            get: {
                                var c = DateComponents()
                                c.hour = appVM.notifHour; c.minute = appVM.notifMinute
                                return Calendar.current.date(from: c) ?? Date()
                            },
                            set: { d in
                                appVM.notifHour   = Calendar.current.component(.hour,   from: d)
                                appVM.notifMinute = Calendar.current.component(.minute, from: d)
                            }
                        ), displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    }
                    .appCard()
                }
                .padding(.horizontal, 16)

                Button("Save Notification Settings") {
                    scheduleAllNotifications()
                    withAnimation(.appSpring) { saved = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        withAnimation(.appSpring) { saved = false }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 16)

                if saved {
                    HStack {
                        Image(systemName: "checkmark.circle.fill").foregroundColor(.statusNormal)
                        Text("Saved!").font(.system(size: 14, weight: .semibold)).foregroundColor(.statusNormal)
                    }
                    .transition(.opacity)
                }

                Spacer(minLength: 60)
            }
            .padding(.top, 16)
        }
        .background(LinearGradient.appBg.ignoresSafeArea())
        .navigationTitle("Notification Settings")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.appSpring, value: saved)
    }

    private func scheduleAllNotifications() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            center.removeAllPendingNotificationRequests()
            if appVM.dailyCareNotif {
                var c = DateComponents(); c.hour = appVM.notifHour; c.minute = appVM.notifMinute
                let content = UNMutableNotificationContent()
                content.title = "BirdMed Daily Care"; content.body = "Time to check your flock!"; content.sound = .default
                center.add(UNNotificationRequest(identifier: "dailyCare", content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: c, repeats: true)))
            }
        }
    }
}

// MARK: - Settings helpers
struct SettingsRow<Content: View>: View {
    let icon: String; let iconColor: Color; let label: String; let content: Content
    init(icon: String, iconColor: Color, label: String, @ViewBuilder content: () -> Content) {
        self.icon = icon; self.iconColor = iconColor; self.label = label; self.content = content()
    }
    var body: some View {
        HStack(spacing: 14) {
            IconBadge(icon: icon, color: iconColor, size: 32)
            Text(label).font(.system(size: 15)).foregroundColor(.textPrimary)
            Spacer()
            content
        }
        .padding(12)
    }
}

struct SettingsRowLink: View {
    let icon: String; let iconColor: Color; let label: String
    var body: some View {
        HStack(spacing: 14) {
            IconBadge(icon: icon, color: iconColor, size: 32)
            Text(label).font(.system(size: 15)).foregroundColor(.textPrimary)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.textInactive)
        }
        .padding(12)
    }
}

struct SavedBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
            Text("Saved!").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
        .background(Color.activeGreen)
        .cornerRadius(20)
        .padding(.top, 60)
    }
}
