import Charts
import SwiftData
import SwiftUI

struct HealthView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\HealthMetricEntry.date)])
    private var metrics: [HealthMetricEntry]

    @Query(sort: [SortDescriptor(\WorkoutVideo.title)])
    private var workouts: [WorkoutVideo]

    @StateObject private var viewModel = HealthViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Body Metrics") {
                    if metrics.isEmpty {
                        ContentUnavailableView("No Health Data", systemImage: "heart", description: Text("Add your body metrics to see trends."))
                            .listRowBackground(Color.clear)
                    } else {
                        Chart(metrics) { metric in
                            if let weight = metric.weightKg {
                                LineMark(x: .value("Date", metric.date), y: .value("Weight", weight))
                                    .foregroundStyle(.blue)
                            }
                            if let waist = metric.waistCm {
                                LineMark(x: .value("Date", metric.date), y: .value("Waist", waist))
                                    .foregroundStyle(.orange)
                            }
                        }
                        .frame(height: 220)
                        .cardSurface()
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                    }
                }

                Section("Workout Videos") {
                    ForEach(workouts) { workout in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(workout.title).font(.headline)
                            Text(workout.videoLink)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Text("\(workout.durationMinutes) min • D\(workout.difficultyLevel) • E\(workout.energyRequired)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .cardSurface()
                        .contentShape(Rectangle())
                        .onTapGesture { viewModel.editingWorkout = workout }
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                    }
                    .onDelete { offsets in
                        viewModel.deleteWorkouts(at: offsets, from: workouts, context: modelContext)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Health")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { viewModel.showingMetricForm = true } label: {
                        Label("Add Metric", systemImage: "waveform.path.ecg")
                    }

                    Button { viewModel.showingWorkoutForm = true } label: {
                        Label("Add Workout", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingMetricForm) { HealthMetricFormView() }
            .sheet(isPresented: $viewModel.showingWorkoutForm) { WorkoutFormView() }
            .sheet(item: $viewModel.editingWorkout) { workout in
                WorkoutFormView(workoutToEdit: workout)
            }
        }
    }
}

#Preview {
    HealthView()
        .modelContainer(PreviewData.container)
}
