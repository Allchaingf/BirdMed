import SwiftUI

struct RecommendationsView: View {
    @EnvironmentObject var store: DataStore
    @State private var filterType: Recommendation.RecommendationType? = nil
    @State private var confirmAddedId: UUID? = nil

    var displayed: [Recommendation] {
        guard let f = filterType else { return store.recommendations }
        return store.recommendations.filter { $0.type == f }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Header card
                HStack(spacing: 16) {
                    IconBadge(icon: "lightbulb.fill", color: .primaryGreen, size: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Smart Recommendations")
                            .font(.system(size: 18, weight: .bold)).foregroundColor(.textPrimary)
                        Text("Tips to improve your flock health")
                            .font(.system(size: 13)).foregroundColor(.textSecondary)
                    }
                    Spacer()
                }
                .appCard()
                .padding(.horizontal, 16)

                // Type filter
                HStack(spacing: 8) {
                    FilterChip3(label: "All", isSelected: filterType == nil, color: .primaryGreen) {
                        withAnimation(.appSpring) { filterType = nil }
                    }
                    ForEach(Recommendation.RecommendationType.allCases, id: \.rawValue) { t in
                        FilterChip3(label: t.rawValue, isSelected: filterType == t, color: t.color) {
                            withAnimation(.appSpring) { filterType = filterType == t ? nil : t }
                        }
                    }
                }
                .padding(.horizontal, 16)

                ForEach(displayed) { rec in
                    RecCard(rec: rec, confirmAddedId: $confirmAddedId)
                        .padding(.horizontal, 16)
                }

                Spacer(minLength: 80)
            }
            .padding(.top, 16)
        }
        .background(LinearGradient.appBg.ignoresSafeArea())
        .navigationTitle("Recommendations")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct FilterChip3: View {
    let label: String; let isSelected: Bool; let color: Color; let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .white : .textSecondary)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(isSelected ? color : Color.freshBg)
                .cornerRadius(20)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(isSelected ? color : Color.dividerGreen, lineWidth: 1))
        }
    }
}

private struct RecCard: View {
    @EnvironmentObject var store: DataStore
    let rec: Recommendation
    @Binding var confirmAddedId: UUID?
    @State private var expanded = false

    var isConfirmed: Bool { confirmAddedId == rec.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(icon: rec.type.icon, color: rec.type.color, size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(rec.type.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(rec.type.color)
                        .textCase(.uppercase)
                    Text(rec.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.textPrimary)
                }
                Spacer()
                if rec.isSaved {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 16)).foregroundColor(.primaryGreen)
                }
            }

            Text(rec.body)
                .font(.system(size: 14))
                .foregroundColor(.textSecondary)
                .lineLimit(expanded ? nil : 2)

            Button {
                withAnimation(.appSpring) { expanded.toggle() }
            } label: {
                Text(expanded ? "Show less" : "Read more")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primaryGreen)
            }

            HStack(spacing: 10) {
                // Add to Tasks
                Button {
                    if !rec.isAddedToTasks {
                        store.addRecToTasks(rec)
                        withAnimation(.appSpring) { confirmAddedId = rec.id }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            if confirmAddedId == rec.id { confirmAddedId = nil }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: rec.isAddedToTasks ? "checkmark.circle.fill" : "plus.circle")
                            .font(.system(size: 14))
                        Text(rec.isAddedToTasks ? "Added to Tasks" : "Add to Tasks")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(rec.isAddedToTasks ? .statusNormal : .white)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(rec.isAddedToTasks ? Color.statusNormal.opacity(0.1) : Color.primaryGreen)
                    .cornerRadius(10)
                }

                // Save
                Button {
                    var updated = rec
                    updated.isSaved.toggle()
                    store.saveRec(updated)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: rec.isSaved ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 14))
                        Text(rec.isSaved ? "Saved" : "Save")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(rec.isSaved ? .primaryGreen : .btnSecondaryText)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(rec.isSaved ? Color.primaryGreen.opacity(0.1) : Color.btnSecondaryBg)
                    .cornerRadius(10)
                }

                Spacer()
            }
        }
        .padding(16)
        .background(Color.cardBg)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(rec.type.color.opacity(0.2), lineWidth: 1.5)
        )
        .appShadow()
        .overlay(
            Group {
                if isConfirmed {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.statusNormal.opacity(0.08))
                        .overlay(
                            HStack {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(.statusNormal)
                                Text("Added to Tasks!").font(.system(size: 15, weight: .semibold)).foregroundColor(.statusNormal)
                            }
                        )
                        .transition(.opacity)
                }
            }
        )
        .animation(.appSpring, value: isConfirmed)
    }
}
