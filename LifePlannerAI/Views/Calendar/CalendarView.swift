import SwiftData
import SwiftUI

struct CalendarView: View {
    @Query(sort: [SortDescriptor(\PlannerTask.priority, order: .reverse)])
    private var tasks: [PlannerTask]
    @Query private var workouts: [WorkoutVideo]
    @Query private var profiles: [UserHabitProfile]
    @Query private var energyEntries: [DailyEnergyEntry]
    @Query private var cycleRecords: [MenstrualCycleRecord]

    @StateObject private var viewModel = CalendarViewModel()

    var body: some View {
        NavigationStack {
            List(viewModel.events) { item in
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(item.tint)
                        .frame(width: 6)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.title).font(.headline)
                        Text(item.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(item.startTime.formatted(date: .omitted, time: .shortened)) - \(item.endTime.formatted(date: .omitted, time: .shortened))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .cardSurface()
                .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                .listRowBackground(Color.clear)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Calendar")
            .task { await reload() }
            .onChange(of: tasks.count) { _, _ in Task { await reload() } }
            .alert("Calendar Error", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { _ in viewModel.errorMessage = nil })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "Unknown error")
            }
        }
    }

    private func reload() async {
        let morningEnergy = energyEntries.last?.morningEnergyLevel ?? 3
        await viewModel.load(
            morningEnergy: morningEnergy,
            tasks: tasks,
            workouts: workouts,
            cycleRecord: cycleRecords.first,
            habitProfile: profiles.first
        )
    }
}

#Preview {
    CalendarView()
        .modelContainer(PreviewData.container)
}
