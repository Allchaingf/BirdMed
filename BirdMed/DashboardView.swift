import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var appVM: AppViewModel
    @State private var showAddGroup  = false
    @State private var showAddRecord = false
    @State private var showAlerts    = false
    @State private var animMetric    = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Header greeting
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Good \(timeOfDay) 👋")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.textSecondary)
                            Text(appVM.farmName)
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .foregroundColor(.textPrimary)
                        }
                        Spacer()
                        // Alert bell
                        Button { showAlerts = true } label: {
                            ZStack(alignment: .topTrailing) {
                                IconBadge(icon: "bell.fill", color: .statusRisk, size: 42)
                                if !store.pendingAlerts.isEmpty {
                                    Circle()
                                        .fill(Color.statusDanger)
                                        .frame(width: 10, height: 10)
                                        .offset(x: 2, y: -2)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // Main Metric Card
                    MetricCard(animMetric: $animMetric)

                    // Quick Actions
                    HStack(spacing: 12) {
                        ActionButton(icon: "plus.circle.fill", label: "Add Group", color: .primaryGreen) {
                            showAddGroup = true
                        }
                        ActionButton(icon: "doc.badge.plus", label: "Add Record", color: .primaryBlue) {
                            showAddRecord = true
                        }
                        ActionButton(icon: "bell.badge.fill", label: "Alerts", color: .statusRisk) {
                            showAlerts = true
                        }
                    }
                    .padding(.horizontal, 16)

                    // Today Tasks
                    TodayTasksCard()

                    // Vaccination Upcoming
                    UpcomingVaccinationsCard()

                    // Active Medications
                    ActiveMedicationsCard()

                    Spacer(minLength: 100)
                }
                .padding(.top, 12)
            }
            .background(LinearGradient.appBg.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showAddGroup) { AddGroupView(isPresented: $showAddGroup) }
        .sheet(isPresented: $showAddRecord) { AddCalendarEventView(isPresented: $showAddRecord) }
        .sheet(isPresented: $showAlerts) { AlertsView() }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) { animMetric = true }
            }
        }
    }

    private var timeOfDay: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Morning" } else if h < 17 { return "Afternoon" } else { return "Evening" }
    }
}

// MARK: - Metric Card
private struct MetricCard: View {
    @EnvironmentObject var store: DataStore
    @Binding var animMetric: Bool

    var healthyCount: Int { store.birdGroups.filter { $0.status == .healthy }.count }
    var atRiskCount:  Int { store.birdGroups.filter { $0.status == .atRisk  }.count }
    var sickCount:    Int { store.birdGroups.filter { $0.status == .sick || $0.status == .underTreatment }.count }
    var total: Int { store.birdGroups.count }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Flock Overview")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.textSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(store.totalBirds)")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(.textPrimary)
                            .scaleEffect(animMetric ? 1.0 : 0.5)
                        Text("birds")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.textSecondary)
                    }
                    Text("\(store.birdGroups.count) groups · \(store.coops.count) coops")
                        .font(.system(size: 13))
                        .foregroundColor(.textInactive)
                }
                Spacer()
                // Status donut
                ZStack {
                    if total > 0 {
                        DonutChart(
                            values: [Double(healthyCount), Double(atRiskCount), Double(sickCount)],
                            colors: [.statusNormal, .statusRisk, .statusDanger],
                            size: 72
                        )
                        .scaleEffect(animMetric ? 1.0 : 0.3)
                    } else {
                        Circle().stroke(Color.dividerGreen, lineWidth: 6).frame(width: 72, height: 72)
                    }
                    VStack(spacing: 0) {
                        Text(total > 0 ? "\(Int(Double(healthyCount)/Double(total)*100))%" : "--")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.statusNormal)
                        Text("OK")
                            .font(.system(size: 10))
                            .foregroundColor(.textInactive)
                    }
                }
                .animation(.spring(response: 0.7, dampingFraction: 0.7), value: animMetric)
            }

            HStack(spacing: 0) {
                StatPill(value: healthyCount, label: "Healthy", color: .statusNormal)
                Divider().frame(height: 30)
                StatPill(value: atRiskCount,  label: "At Risk", color: .statusRisk)
                Divider().frame(height: 30)
                StatPill(value: sickCount,    label: "Sick",    color: .statusDanger)
            }
            .padding(.vertical, 4)
            .background(Color.freshBg)
            .cornerRadius(12)
        }
        .appCard()
        .padding(.horizontal, 16)
    }
}

private struct StatPill: View {
    let value: Int; let label: String; let color: Color
    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(color)
            Text(label).font(.system(size: 11)).foregroundColor(.textInactive)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Donut Chart
private struct DonutChart: View {
    let values: [Double]; let colors: [Color]; let size: CGFloat
    var total: Double { values.reduce(0, +) }
    var body: some View {
        Canvas { ctx, canvasSize in
            guard total > 0 else { return }
            let center = CGPoint(x: canvasSize.width/2, y: canvasSize.height/2)
            let radius = min(canvasSize.width, canvasSize.height)/2
            let lineW: CGFloat = 8
            var start: Double = -90
            for (i, v) in values.enumerated() {
                let sweep = 360 * v / total
                let end = start + sweep
                var path = Path()
                path.addArc(center: center, radius: radius - lineW/2,
                            startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
                ctx.stroke(path, with: .color(colors[i % colors.count]),
                           style: StrokeStyle(lineWidth: lineW, lineCap: .butt))
                start = end
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Today Tasks Card
private struct TodayTasksCard: View {
    @EnvironmentObject var store: DataStore
    @State private var showTasks = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Today's Tasks", action: { showTasks = true })
            if store.todayTasks.isEmpty {
                Text("All done for today! ✅")
                    .font(.system(size: 15))
                    .foregroundColor(.textInactive)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            } else {
                ForEach(store.todayTasks.prefix(3)) { task in
                    HStack(spacing: 12) {
                        Button { withAnimation(.appSpring) { store.toggleTask(task) } } label: {
                            ZStack {
                                Circle()
                                    .stroke(task.priority.color, lineWidth: 2)
                                    .frame(width: 24, height: 24)
                                if task.isDone {
                                    Circle().fill(task.priority.color).frame(width: 18, height: 18)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(task.isDone ? .textInactive : .textPrimary)
                                .strikethrough(task.isDone)
                            Text(task.category.rawValue)
                                .font(.system(size: 12))
                                .foregroundColor(.textInactive)
                        }
                        Spacer()
                        IconBadge(icon: task.category.icon, color: task.category.color, size: 28)
                    }
                }
                if store.todayTasks.count > 3 {
                    Button("See \(store.todayTasks.count - 3) more...") { showTasks = true }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.primaryGreen)
                }
            }
        }
        .appCard()
        .padding(.horizontal, 16)
        .sheet(isPresented: $showTasks) { TasksView() }
    }
}

// MARK: - Upcoming Vaccinations Card
private struct UpcomingVaccinationsCard: View {
    @EnvironmentObject var store: DataStore
    @State private var showVax = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Upcoming Vaccines", action: { showVax = true })

            if store.overdueVaccinations.isEmpty && store.upcomingVaccinations.isEmpty {
                EmptyStateView(icon: "syringe.fill", title: "No vaccines scheduled", message: "Add a vaccination plan for your bird groups.")
            } else {
                if !store.overdueVaccinations.isEmpty {
                    ForEach(store.overdueVaccinations.prefix(2)) { v in
                        VaccinationRowSmall(v: v, color: .statusDanger, label: "OVERDUE")
                    }
                }
                ForEach(store.upcomingVaccinations.prefix(2)) { v in
                    let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: v.scheduledDate).day ?? 0
                    VaccinationRowSmall(v: v, color: .accentCyan, label: "In \(daysLeft)d")
                }
            }
        }
        .appCard()
        .padding(.horizontal, 16)
        .sheet(isPresented: $showVax) { VaccinationView() }
    }
}

private struct VaccinationRowSmall: View {
    @EnvironmentObject var store: DataStore
    let v: Vaccination; let color: Color; let label: String
    var body: some View {
        HStack(spacing: 12) {
            IconBadge(icon: "syringe.fill", color: color, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(v.vaccineName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.textPrimary)
                Text(store.groupName(v.groupId))
                    .font(.system(size: 12))
                    .foregroundColor(.textSecondary)
            }
            Spacer()
            StatusBadge(text: label, color: color)
        }
    }
}

// MARK: - Active Medications Card
private struct ActiveMedicationsCard: View {
    @EnvironmentObject var store: DataStore
    @State private var showMeds = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Active Medications", action: { showMeds = true })
            if store.activeMedications.isEmpty {
                Text("No active medications")
                    .font(.system(size: 15))
                    .foregroundColor(.textInactive)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            } else {
                ForEach(store.activeMedications.prefix(2)) { m in
                    HStack(spacing: 12) {
                        IconBadge(icon: m.category.icon, color: m.category.color, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.textPrimary)
                            Text("\(store.groupName(m.groupId)) · \(m.daysLeft)d left")
                                .font(.system(size: 12))
                                .foregroundColor(.textSecondary)
                        }
                        Spacer()
                        ProgressRing(progress: m.progress, color: m.category.color, size: 32)
                    }
                }
            }
        }
        .appCard()
        .padding(.horizontal, 16)
        .sheet(isPresented: $showMeds) { MedicationsView() }
    }
}

// MARK: - Action Button
private struct ActionButton: View {
    let icon: String; let label: String; let color: Color; let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(color)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.1))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.2), lineWidth: 1))
        }
    }
}
