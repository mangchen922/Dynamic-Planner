import Foundation
import SwiftData

@MainActor
final class HealthViewModel: ObservableObject {
    @Published var showingMetricForm = false
    @Published var showingWorkoutForm = false
    @Published var editingWorkout: WorkoutVideo?

    func deleteMetrics(at offsets: IndexSet, from metrics: [HealthMetricEntry], context: ModelContext) {
        offsets.map { metrics[$0] }.forEach(context.delete)
        try? context.save()
    }

    func deleteWorkouts(at offsets: IndexSet, from workouts: [WorkoutVideo], context: ModelContext) {
        offsets.map { workouts[$0] }.forEach(context.delete)
        try? context.save()
    }
}
