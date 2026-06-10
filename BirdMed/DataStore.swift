import Foundation
import Combine

final class DataStore: ObservableObject {
    static let shared = DataStore()

    @Published var birdGroups:    [BirdGroup]     = []
    @Published var coops:         [Coop]          = []
    @Published var vaccinations:  [Vaccination]   = []
    @Published var medications:   [Medication]    = []
    @Published var calendarEvents:[CalendarEvent] = []
    @Published var tasks:         [BirdTask]      = []
    @Published var alerts:        [BirdAlert]     = []
    @Published var notes:         [BirdNote]      = []
    @Published var expenses:      [Expense]       = []
    @Published var history:       [HistoryRecord] = []
    @Published var recommendations:[Recommendation] = []

    private let enc = JSONEncoder()
    private let dec = JSONDecoder()

    init() {
        load()
        if birdGroups.isEmpty { seedSampleData() }
        if recommendations.isEmpty { buildDefaultRecommendations() }
        checkAutoAlerts()
    }

    // MARK: - Persistence
    func save() {
        persist(birdGroups,     key: "birdGroups")
        persist(coops,          key: "coops")
        persist(vaccinations,   key: "vaccinations")
        persist(medications,    key: "medications")
        persist(calendarEvents, key: "calendarEvents")
        persist(tasks,          key: "tasks")
        persist(alerts,         key: "alerts")
        persist(notes,          key: "notes")
        persist(expenses,       key: "expenses")
        persist(history,        key: "historyRecords")
        persist(recommendations,key: "recommendations")
    }

    private func load() {
        birdGroups     = fetch("birdGroups")
        coops          = fetch("coops")
        vaccinations   = fetch("vaccinations")
        medications    = fetch("medications")
        calendarEvents = fetch("calendarEvents")
        tasks          = fetch("tasks")
        alerts         = fetch("alerts")
        notes          = fetch("notes")
        expenses       = fetch("expenses")
        history        = fetch("historyRecords")
        recommendations = fetch("recommendations")
    }

    private func persist<T: Encodable>(_ val: [T], key: String) {
        if let d = try? enc.encode(val) { UserDefaults.standard.set(d, forKey: key) }
    }

    private func fetch<T: Decodable>(_ key: String) -> [T] {
        guard let d = UserDefaults.standard.data(forKey: key),
              let v = try? dec.decode([T].self, from: d) else { return [] }
        return v
    }

    private func log(_ action: String, target: String, type: HistoryRecord.HistoryType) {
        let r = HistoryRecord(action: action, target: target, date: Date(), type: type)
        history.insert(r, at: 0)
        if history.count > 300 { history = Array(history.prefix(300)) }
    }

    // MARK: - Bird Groups
    func addGroup(_ g: BirdGroup) {
        birdGroups.append(g); log("Added bird group", target: g.name, type: .created); save()
    }
    func updateGroup(_ g: BirdGroup) {
        if let i = birdGroups.firstIndex(where: { $0.id == g.id }) {
            birdGroups[i] = g; log("Updated", target: g.name, type: .updated); save()
        }
    }
    func deleteGroup(_ g: BirdGroup) {
        birdGroups.removeAll { $0.id == g.id }; log("Deleted group", target: g.name, type: .deleted); save()
    }

    // MARK: - Coops
    func addCoop(_ c: Coop) {
        coops.append(c); log("Added coop", target: c.name, type: .created); save()
    }
    func updateCoop(_ c: Coop) {
        if let i = coops.firstIndex(where: { $0.id == c.id }) {
            coops[i] = c; log("Updated coop", target: c.name, type: .updated); save()
        }
    }
    func deleteCoop(_ c: Coop) {
        coops.removeAll { $0.id == c.id }; log("Deleted coop", target: c.name, type: .deleted); save()
    }
    func occupancy(for coop: Coop) -> Int {
        birdGroups.filter { $0.coopId == coop.id }.reduce(0) { $0 + $1.count }
    }

    // MARK: - Vaccinations
    func addVaccination(_ v: Vaccination) {
        vaccinations.append(v)
        let g = groupName(v.groupId)
        log("Scheduled vaccination", target: "\(v.vaccineName) for \(g)", type: .created); save()
    }
    func updateVaccination(_ v: Vaccination) {
        if let i = vaccinations.firstIndex(where: { $0.id == v.id }) {
            vaccinations[i] = v; save()
        }
    }
    func deleteVaccination(_ v: Vaccination) {
        vaccinations.removeAll { $0.id == v.id }; save()
    }
    func markVaccineDone(_ v: Vaccination) {
        if let i = vaccinations.firstIndex(where: { $0.id == v.id }) {
            vaccinations[i].isCompleted = true
            vaccinations[i].completedDate = Date()
            let g = groupName(v.groupId)
            log("Completed vaccination", target: "\(v.vaccineName) for \(g)", type: .completed)
            resolveAlert(matching: "Missed: \(v.vaccineName)")
            save()
        }
    }

    // MARK: - Medications
    func addMedication(_ m: Medication) {
        medications.append(m)
        log("Started medication", target: "\(m.name) for \(groupName(m.groupId))", type: .created); save()
    }
    func updateMedication(_ m: Medication) {
        if let i = medications.firstIndex(where: { $0.id == m.id }) {
            medications[i] = m; save()
        }
    }
    func deleteMedication(_ m: Medication) {
        medications.removeAll { $0.id == m.id }; save()
    }
    func markMedicationDone(_ m: Medication) {
        if let i = medications.firstIndex(where: { $0.id == m.id }) {
            medications[i].isCompleted = true
            log("Completed medication", target: "\(m.name) for \(groupName(m.groupId))", type: .completed); save()
        }
    }

    // MARK: - Calendar Events
    func addEvent(_ e: CalendarEvent) {
        calendarEvents.append(e); log("Added event", target: e.title, type: .created); save()
    }
    func updateEvent(_ e: CalendarEvent) {
        if let i = calendarEvents.firstIndex(where: { $0.id == e.id }) {
            calendarEvents[i] = e; save()
        }
    }
    func deleteEvent(_ e: CalendarEvent) {
        calendarEvents.removeAll { $0.id == e.id }; save()
    }
    func toggleEventDone(_ e: CalendarEvent) {
        if let i = calendarEvents.firstIndex(where: { $0.id == e.id }) {
            calendarEvents[i].isCompleted.toggle()
            if calendarEvents[i].isCompleted { log("Completed event", target: e.title, type: .completed) }
            save()
        }
    }
    func events(on date: Date) -> [CalendarEvent] {
        calendarEvents.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
    func hasEvents(on date: Date) -> Bool { !events(on: date).isEmpty }

    // MARK: - Tasks
    func addTask(_ t: BirdTask) {
        tasks.append(t); log("Created task", target: t.title, type: .created); save()
    }
    func updateTask(_ t: BirdTask) {
        if let i = tasks.firstIndex(where: { $0.id == t.id }) {
            tasks[i] = t; save()
        }
    }
    func toggleTask(_ t: BirdTask) {
        if let i = tasks.firstIndex(where: { $0.id == t.id }) {
            tasks[i].isDone.toggle()
            if tasks[i].isDone { log("Completed task", target: t.title, type: .completed) }
            save()
        }
    }
    func deleteTask(_ t: BirdTask) {
        tasks.removeAll { $0.id == t.id }; save()
    }
    var todayTasks: [BirdTask] {
        tasks.filter { Calendar.current.isDateInToday($0.dueDate) }
             .sorted { !$0.isDone && $1.isDone }
    }

    // MARK: - Alerts
    func addAlert(_ a: BirdAlert) {
        guard !alerts.contains(where: { $0.title == a.title && !$0.isResolved }) else { return }
        alerts.append(a); save()
    }
    func resolveAlert(_ a: BirdAlert) {
        if let i = alerts.firstIndex(where: { $0.id == a.id }) {
            alerts[i].isResolved = true
            log("Resolved alert", target: a.title, type: .completed); save()
        }
    }
    func snoozeAlert(_ a: BirdAlert) {
        if let i = alerts.firstIndex(where: { $0.id == a.id }) {
            alerts[i].isSnoozed = true; save()
        }
    }
    private func resolveAlert(matching title: String) {
        if let i = alerts.firstIndex(where: { $0.title == title }) {
            alerts[i].isResolved = true; save()
        }
    }
    var pendingAlerts: [BirdAlert] {
        alerts.filter { !$0.isResolved && !$0.isSnoozed }
    }

    // MARK: - Notes
    func addNote(_ n: BirdNote) {
        notes.insert(n, at: 0); log("Added note", target: String(n.content.prefix(30)), type: .created); save()
    }
    func updateNote(_ n: BirdNote) {
        if let i = notes.firstIndex(where: { $0.id == n.id }) {
            notes[i] = n; save()
        }
    }
    func deleteNote(_ n: BirdNote) {
        notes.removeAll { $0.id == n.id }; save()
    }

    // MARK: - Expenses
    func addExpense(_ e: Expense) {
        expenses.insert(e, at: 0)
        log("Added expense", target: "\(e.category.rawValue): $\(String(format: "%.2f", e.amount))", type: .created); save()
    }
    func deleteExpense(_ e: Expense) {
        expenses.removeAll { $0.id == e.id }; save()
    }
    var totalExpenses: Double { expenses.reduce(0) { $0 + $1.amount } }
    func expenses(for month: Date) -> [Expense] {
        let cal = Calendar.current
        return expenses.filter { cal.isDate($0.date, equalTo: month, toGranularity: .month) }
    }

    // MARK: - Recommendations
    func saveRec(_ r: Recommendation) {
        if let i = recommendations.firstIndex(where: { $0.id == r.id }) {
            recommendations[i] = r; save()
        }
    }
    func addRecToTasks(_ r: Recommendation) {
        let t = BirdTask(title: r.title, taskDescription: r.body, isDone: false,
                         dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date(),
                         category: .health, groupId: nil, priority: .medium)
        addTask(t)
        if let i = recommendations.firstIndex(where: { $0.id == r.id }) {
            recommendations[i].isAddedToTasks = true; save()
        }
    }

    // MARK: - Computed
    var totalBirds: Int { birdGroups.reduce(0) { $0 + $1.count } }
    var upcomingVaccinations: [Vaccination] {
        vaccinations.filter { $0.isUpcoming }.sorted { $0.scheduledDate < $1.scheduledDate }
    }
    var overdueVaccinations: [Vaccination] {
        vaccinations.filter { $0.isOverdue }
    }
    var activeMedications: [Medication] {
        medications.filter { !$0.isCompleted && $0.endDate >= Date() }
    }

    // MARK: - Helpers
    func groupName(_ id: UUID?) -> String {
        guard let id = id else { return "All Groups" }
        return birdGroups.first(where: { $0.id == id })?.name ?? "Unknown"
    }
    func coopName(_ id: UUID?) -> String {
        guard let id = id else { return "No Coop" }
        return coops.first(where: { $0.id == id })?.name ?? "Unknown"
    }

    // MARK: - Auto Alert Generation
    func checkAutoAlerts() {
        for v in overdueVaccinations {
            let title = "Missed: \(v.vaccineName)"
            let g = groupName(v.groupId)
            addAlert(BirdAlert(title: title,
                               alertDescription: "Vaccination overdue for \(g).",
                               severity: .missed, isResolved: false, isSnoozed: false,
                               date: Date(), groupId: v.groupId))
        }
        for m in activeMedications where m.daysLeft <= 1 {
            let title = "Ending Soon: \(m.name)"
            addAlert(BirdAlert(title: title,
                               alertDescription: "Medication ends within 24h for \(groupName(m.groupId)).",
                               severity: .checkNeeded, isResolved: false, isSnoozed: false,
                               date: Date(), groupId: m.groupId))
        }
    }

    // MARK: - Default Recommendations
    private func buildDefaultRecommendations() {
        recommendations = [
            Recommendation(title: "Schedule Annual Vaccinations",
                           body: "Set up annual plans for Newcastle Disease and Avian Influenza for all groups.",
                           type: .add, isAddedToTasks: false, isSaved: false, date: Date()),
            Recommendation(title: "Check Water Dispensers Weekly",
                           body: "Regular water quality checks prevent bacterial growth. Clean dispensers every 7 days.",
                           type: .check, isAddedToTasks: false, isSaved: false, date: Date()),
            Recommendation(title: "Update Coop Ventilation Records",
                           body: "Good ventilation reduces respiratory disease risk. Record coop conditions monthly.",
                           type: .change, isAddedToTasks: false, isSaved: false, date: Date()),
            Recommendation(title: "Add Vitamin D3 Supplements",
                           body: "Vitamin D3 and E supplements during winter improve flock immunity.",
                           type: .add, isAddedToTasks: false, isSaved: false, date: Date()),
            Recommendation(title: "Monitor Feed Consumption Daily",
                           body: "Sudden drops in feed intake can indicate illness. Track consumption per group.",
                           type: .check, isAddedToTasks: false, isSaved: false, date: Date()),
        ]
        save()
    }

    // MARK: - Sample Data
    private func seedSampleData() {
        let cal = Calendar.current
        func daysAgo(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: Date()) ?? Date() }
        func daysAhead(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: Date()) ?? Date() }

        let coop1 = Coop(name: "Main Coop A", capacity: 100, condition: .good, notes: "Large ventilated coop")
        let coop2 = Coop(name: "Coop B", capacity: 50, condition: .fair, notes: "Needs new feeders")
        coops = [coop1, coop2]

        let g1 = BirdGroup(name: "Layer Hens #1", type: .chicken, count: 48, ageMonths: 14,
                            coopId: coop1.id, notes: "Good layers, vaccinated last spring",
                            status: .healthy, createdAt: daysAgo(180))
        let g2 = BirdGroup(name: "Broiler Batch #3", type: .chicken, count: 32, ageMonths: 3,
                            coopId: coop2.id, notes: "Growing well",
                            status: .atRisk, createdAt: daysAgo(30))
        let g3 = BirdGroup(name: "Duck Flock", type: .duck, count: 15, ageMonths: 8,
                            coopId: coop1.id, notes: "Free range during day",
                            status: .healthy, createdAt: daysAgo(90))
        birdGroups = [g1, g2, g3]

        vaccinations = [
            Vaccination(groupId: g1.id, vaccineName: "Newcastle Disease", dose: "1.0 ml/bird",
                        scheduledDate: daysAhead(3), durationDays: 14, isCompleted: false,
                        completedDate: nil, notes: "Annual booster", isMissed: false),
            Vaccination(groupId: g2.id, vaccineName: "Marek's Disease", dose: "0.2 ml/bird",
                        scheduledDate: daysAgo(2), durationDays: 1, isCompleted: false,
                        completedDate: nil, notes: "Overdue – urgent!", isMissed: true),
            Vaccination(groupId: g3.id, vaccineName: "Duck Virus Hepatitis", dose: "0.5 ml/bird",
                        scheduledDate: daysAhead(10), durationDays: 7, isCompleted: false,
                        completedDate: nil, notes: "", isMissed: false),
        ]

        medications = [
            Medication(groupId: g2.id, name: "Amoxicillin", dose: "10 mg/kg",
                       frequency: .twiceDaily, startDate: daysAgo(3), endDate: daysAhead(4),
                       isCompleted: false, notes: "Respiratory infection", category: .antibiotic),
            Medication(groupId: g1.id, name: "Vitamin D3 Complex", dose: "5 ml/L water",
                       frequency: .daily, startDate: Date(), endDate: daysAhead(14),
                       isCompleted: false, notes: "Winter supplement", category: .vitamin),
        ]

        tasks = [
            BirdTask(title: "Clean Coop A", taskDescription: "Full deep clean, replace bedding",
                     isDone: false, dueDate: Date(), category: .cleaning, groupId: g1.id, priority: .high),
            BirdTask(title: "Check Water Systems", taskDescription: "Inspect all drinkers for leaks",
                     isDone: false, dueDate: Date(), category: .water, groupId: nil, priority: .medium),
            BirdTask(title: "Prepare Medicated Feed", taskDescription: "Mix meds into layer feed",
                     isDone: true, dueDate: daysAgo(1), category: .feed, groupId: g2.id, priority: .high),
        ]

        calendarEvents = [
            CalendarEvent(title: "Newcastle Vaccination", date: daysAhead(3),
                          type: .vaccination, groupId: g1.id, notes: "Booster shot", isCompleted: false),
            CalendarEvent(title: "Coop Cleaning Day", date: daysAhead(1),
                          type: .care, groupId: nil, notes: "All coops", isCompleted: false),
            CalendarEvent(title: "Vet Checkup", date: daysAhead(7),
                          type: .checkup, groupId: g2.id, notes: "Follow-up on respiratory issue", isCompleted: false),
        ]

        alerts = [
            BirdAlert(title: "Missed: Marek's Disease",
                      alertDescription: "Vaccination overdue for Broiler Batch #3. Scheduled 2 days ago.",
                      severity: .missed, isResolved: false, isSnoozed: false, date: Date(), groupId: g2.id),
            BirdAlert(title: "Risk: Respiratory Symptoms",
                      alertDescription: "Monitor Broiler Batch #3 closely for worsening symptoms.",
                      severity: .risk, isResolved: false, isSnoozed: false, date: Date(), groupId: g2.id),
        ]

        expenses = [
            Expense(category: .feed, amount: 245.50, date: daysAgo(5),
                    notes: "Layer pellets 50kg x 3", groupId: g1.id),
            Expense(category: .medicine, amount: 89.00, date: daysAgo(3),
                    notes: "Amoxicillin course", groupId: g2.id),
            Expense(category: .equipment, amount: 35.00, date: daysAgo(10),
                    notes: "Replacement water nipples", groupId: nil),
        ]

        history = [
            HistoryRecord(action: "Added bird group", target: "Layer Hens #1", date: daysAgo(30), type: .created),
            HistoryRecord(action: "Scheduled vaccination", target: "Newcastle Disease", date: daysAgo(5), type: .created),
            HistoryRecord(action: "Started medication", target: "Amoxicillin for Broiler Batch #3", date: daysAgo(3), type: .created),
            HistoryRecord(action: "Added expense", target: "Feed: $245.50", date: daysAgo(5), type: .created),
            HistoryRecord(action: "Completed task", target: "Prepare Medicated Feed", date: daysAgo(1), type: .completed),
        ]

        notes = [
            BirdNote(groupId: g2.id, content: "Noticed slight wheezing in 3 birds. Separated them immediately. Will monitor closely.", date: daysAgo(3)),
            BirdNote(groupId: g1.id, content: "Egg production stable at ~42/day. No abnormalities.", date: daysAgo(7)),
        ]

        save()
    }
}
