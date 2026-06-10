import SwiftUI

struct CoopsView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var selected: Coop? = nil

    var body: some View {
        ScrollView {
            if store.coops.isEmpty {
                EmptyStateView(icon: "building.2.fill", title: "No Coops",
                               message: "Add your first coop to start organizing bird groups.")
                    .padding(.top, 60)
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(store.coops) { coop in
                        CoopCard(coop: coop)
                            .onTapGesture { selected = coop }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { store.deleteCoop(coop) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                .padding(16)
                .padding(.bottom, 80)
            }
        }
        .background(LinearGradient.appBg.ignoresSafeArea())
        .navigationTitle("Coops & Housing")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.primaryGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddCoopView(isPresented: $showAdd) }
        .sheet(item: $selected) { c in CoopDetailView(coop: c) }
    }
}

// MARK: - Coop Card
struct CoopCard: View {
    @EnvironmentObject var store: DataStore
    let coop: Coop

    var occupied: Int { store.occupancy(for: coop) }
    var utilization: Double { coop.capacity > 0 ? Double(occupied) / Double(coop.capacity) : 0 }
    var utilizationColor: Color { utilization > 0.9 ? .statusDanger : utilization > 0.7 ? .statusRisk : .statusNormal }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                IconBadge(icon: "building.2.fill", color: .actionOrange, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(coop.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.textPrimary)
                    StatusBadge(text: coop.condition.rawValue, color: coop.condition.color)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("\(occupied)/\(coop.capacity)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(utilizationColor)
                    Text("occupied")
                        .font(.system(size: 11))
                        .foregroundColor(.textInactive)
                }
            }

            // Capacity bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Capacity")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.textSecondary)
                    Spacer()
                    Text("\(Int(utilization * 100))%")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(utilizationColor)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.freshBg)
                        Capsule()
                            .fill(utilizationColor)
                            .frame(width: geo.size.width * utilization)
                    }
                }
                .frame(height: 8)
            }

            if !coop.notes.isEmpty {
                Text(coop.notes)
                    .font(.system(size: 13))
                    .foregroundColor(.textSecondary)
                    .lineLimit(2)
            }
        }
        .appCard()
    }
}

// MARK: - Add Coop
struct AddCoopView: View {
    @EnvironmentObject var store: DataStore
    @Binding var isPresented: Bool
    @State private var name = ""; @State private var capacity = ""; @State private var notes = ""
    @State private var condition = Coop.CoopCondition.good
    @State private var showValidation = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    FormRow("Coop Name") {
                        AppTextField(placeholder: "e.g. Main Coop A", text: $name, icon: "building.2.fill")
                        if showValidation && name.isEmpty { Text("Name required").font(.system(size: 12)).foregroundColor(.statusDanger) }
                    }
                    FormRow("Capacity (birds)") {
                        AppTextField(placeholder: "e.g. 100", text: $capacity, icon: "number")
                    }
                    FormRow("Condition") {
                        Picker("Condition", selection: $condition) {
                            ForEach(Coop.CoopCondition.allCases, id: \.rawValue) { c in Text(c.rawValue).tag(c) }
                        }.pickerStyle(.segmented)
                    }
                    FormRow("Notes") { AppTextField(placeholder: "Additional notes", text: $notes) }
                    Button("Save Coop") {
                        guard !name.isEmpty else { showValidation = true; return }
                        store.addCoop(Coop(name: name, capacity: Int(capacity) ?? 0, condition: condition, notes: notes))
                        isPresented = false
                    }.buttonStyle(PrimaryButtonStyle())
                }
                .padding(20)
            }
            .background(LinearGradient.appBg.ignoresSafeArea())
            .navigationTitle("Add Coop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { isPresented = false }.foregroundColor(.primaryGreen)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Coop Detail
struct CoopDetailView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.dismiss) var dismiss
    let coop: Coop
    var groups: [BirdGroup] { store.birdGroups.filter { $0.coopId == coop.id } }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    CoopCard(coop: coop).padding(.horizontal, 16)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Bird Groups (\(groups.count))")
                        if groups.isEmpty {
                            Text("No groups assigned to this coop")
                                .font(.system(size: 14)).foregroundColor(.textInactive)
                        } else {
                            ForEach(groups) { g in
                                HStack(spacing: 12) {
                                    Text(g.type.emoji).font(.system(size: 28))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(g.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.textPrimary)
                                        Text("\(g.count) birds · \(g.ageText)").font(.system(size: 13)).foregroundColor(.textSecondary)
                                    }
                                    Spacer()
                                    StatusBadge(text: g.status.rawValue, color: g.status.color)
                                }
                                .padding(.vertical, 6)
                                AppDivider()
                            }
                        }
                    }
                    .appCard()
                    .padding(.horizontal, 16)

                    Button("Delete Coop") { store.deleteCoop(coop); dismiss() }
                        .buttonStyle(DestructiveButtonStyle()).padding(.horizontal, 16)

                    Spacer(minLength: 40)
                }
                .padding(.top, 16)
            }
            .background(LinearGradient.appBg.ignoresSafeArea())
            .navigationTitle(coop.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }.foregroundColor(.primaryGreen)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
