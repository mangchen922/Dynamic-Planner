import SwiftData
import SwiftUI

@main
struct LifePlannerAIApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [
            PlannerTask.self,
            Milestone.self,
            DailyEnergyEntry.self,
            UserHabitProfile.self,
            HealthMetricEntry.self,
            WorkoutVideo.self,
            MenstrualCycleRecord.self,
            HabitLearningEvent.self,
            TaskTimeLog.self
        ])
    }
}
