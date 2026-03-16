import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\PlannerTask.priority, order: .reverse)])
    private var tasks: [PlannerTask]

    @Query private var profiles: [UserHabitProfile]
    @Query private var workouts: [WorkoutVideo]
    @Query private var cycleRecords: [MenstrualCycleRecord]

    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Morning Energy", systemImage: "sun.max.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)

                        HStack {
                            Text("Energy")
                            Spacer()
                            Text("\(viewModel.selectedMorningEnergy)/5")
                                .fontWeight(.semibold)
                        }

                        Slider(
                            value: Binding(
                                get: { Double(viewModel.selectedMorningEnergy) },
                                set: { viewModel.selectedMorningEnergy = Int($0.rounded()) }
                            ),
                            in: 1...5,
                            step: 1
                        )

                        Toggle("Write accepted tasks to Apple Calendar", isOn: $viewModel.writeAcceptedTasksToCalendar)
                            .font(.subheadline)

                        Text("Calendar permission: \(permissionText)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Button {
                            viewModel.saveEnergy(context: modelContext)
                            Task { await reloadPlan() }
                        } label: {
                            Label("Save & Generate Plan", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .cardSurface()
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section("Today's AI Suggestions") {
                    if viewModel.suggestions.isEmpty {
                        ContentUnavailableView(
                            "No Suggestions Yet",
                            systemImage: "calendar.badge.clock",
                            description: Text("Enter your morning energy to generate today's plan.")
                        )
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(viewModel.suggestions) { item in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Circle()
                                        .fill(item.scheduledTask.task.category.color)
                                        .frame(width: 10, height: 10)
                                    Text(item.scheduledTask.task.title)
                                        .font(.headline)
                                    Spacer()
                                    Text("\(item.scheduledTask.durationMinutes)m")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Text("\(item.scheduledTask.startTime.formatted(date: .omitted, time: .shortened)) - \(item.scheduledTask.endTime.formatted(date: .omitted, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                HStack {
                                    Button("Accept") { viewModel.acceptSuggestion(item.id, context: modelContext) }
                                        .buttonStyle(.borderedProminent)
                                    Button("Edit") { viewModel.editSuggestion(item.id, context: modelContext) }
                                        .buttonStyle(.bordered)
                                    Button("Reject", role: .destructive) { viewModel.rejectSuggestion(item.id, context: modelContext) }
                                        .buttonStyle(.bordered)
                                }

                                statusLabel(for: item.status)
                            }
                            .cardSurface()
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                            .listRowBackground(Color.clear)
                        }
                    }
                }

                if let workout = viewModel.dailyPlan?.scheduledWorkout {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Suggested Workout", systemImage: "figure.run")
                                .font(.headline)
                                .foregroundStyle(.green)
                            Text(workout.workout.title).font(.headline)
                            Text("\(workout.startTime.formatted(date: .omitted, time: .shortened)) - \(workout.endTime.formatted(date: .omitted, time: .shortened))")
                                .font(.caption)
                            Text("Phase: \(workout.cyclePhase.rawValue.capitalized)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .cardSurface()
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                    }
                }

                Section {
                    HStack {
                        Label("Remaining Available Time", systemImage: "clock")
                        Spacer()
                        Text("\(viewModel.remainingAvailableMinutes) min")
                            .fontWeight(.semibold)
                    }
                    .cardSurface()
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Home")
            .task { await reloadPlan() }
            .onChange(of: tasks.count) { _, _ in Task { await reloadPlan() } }
            .onChange(of: viewModel.selectedMorningEnergy) { _, _ in Task { await reloadPlan() } }
            .alert("Calendar Error", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { _ in viewModel.errorMessage = nil })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "Unknown error")
            }
        }
    }

    private var permissionText: String {
        switch viewModel.calendarPermission {
        case .authorized: return "Authorized"
        case .writeOnly: return "Write Only"
        case .notDetermined: return "Not Determined"
        case .denied: return "Denied"
        case .restricted: return "Restricted"
        case .unknown: return "Unknown"
        }
    }

    @ViewBuilder
    private func statusLabel(for status: SuggestedTaskItem.Status) -> some View {
        switch status {
        case .pending: Text("Pending").font(.caption2).foregroundStyle(.secondary)
        case .accepted: Text("Accepted").font(.caption2).foregroundStyle(.green)
        case .rejected: Text("Rejected").font(.caption2).foregroundStyle(.red)
        }
    }

    private func reloadPlan() async {
        await viewModel.loadSuggestions(
            tasks: tasks,
            workouts: workouts,
            cycleRecord: cycleRecords.first,
            habitProfile: profiles.first
        )
    }
}

#Preview {
    HomeView()
        .modelContainer(PreviewData.container)
}
