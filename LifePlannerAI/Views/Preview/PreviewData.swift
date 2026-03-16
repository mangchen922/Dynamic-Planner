import SwiftData
import SwiftUI

enum PreviewData {
    @MainActor
    static var container: ModelContainer = {
        let schema = Schema([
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

        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: configuration)
        let context = container.mainContext

        let milestone = Milestone(title: "Launch MVP", deadline: .now.addingTimeInterval(60 * 60 * 24 * 5))

        let tasks = [
            PlannerTask(
                title: "Deep work: Product architecture",
                category: .workCareer,
                priority: 5,
                energyRequired: 5,
                estimatedDurationMinutes: 120,
                deadline: .now.addingTimeInterval(60 * 60 * 24 * 1),
                relatedMilestone: milestone
            ),
            PlannerTask(
                title: "Read AI planning paper",
                category: .selfDevelopment,
                priority: 4,
                energyRequired: 3,
                estimatedDurationMinutes: 60
            ),
            PlannerTask(
                title: "Plan weekend day trip",
                category: .experienceExploration,
                priority: 2,
                energyRequired: 2,
                estimatedDurationMinutes: 45
            ),
            PlannerTask(
                title: "Mobility + stretch",
                category: .healthLifestyle,
                priority: 3,
                energyRequired: 2,
                estimatedDurationMinutes: 30
            )
        ]

        let profile = UserHabitProfile(
            preferredFocusHours: [9, 10, 11],
            preferredWorkoutHours: [18, 19],
            averageTaskDurationAdjustment: 1.0,
            categoryTimePreference: [
                .workCareer: [9, 10],
                .selfDevelopment: [14, 20],
                .healthLifestyle: [18]
            ]
        )

        let workout = WorkoutVideo(
            title: "30-min Strength Circuit",
            videoLink: "https://example.com/workout",
            durationMinutes: 30,
            difficultyLevel: 3,
            energyRequired: 3
        )

        let metric = HealthMetricEntry(date: .now, weightKg: 62.5, waistCm: 73, hipCm: 95, thighCm: 53)
        let cycle = MenstrualCycleRecord(cycleStartDate: .now.addingTimeInterval(-60 * 60 * 24 * 3))

        let logs = [
            TaskTimeLog(date: .now.addingTimeInterval(-60 * 60 * 24 * 1), actualDurationMinutes: 120, category: .workCareer, task: tasks[0]),
            TaskTimeLog(date: .now.addingTimeInterval(-60 * 60 * 24 * 2), actualDurationMinutes: 45, category: .selfDevelopment, task: tasks[1]),
            TaskTimeLog(date: .now.addingTimeInterval(-60 * 60 * 24 * 3), actualDurationMinutes: 30, category: .healthLifestyle, task: tasks[3]),
            TaskTimeLog(date: .now.addingTimeInterval(-60 * 60 * 24 * 4), actualDurationMinutes: 50, category: .experienceExploration, task: tasks[2])
        ]

        context.insert(milestone)
        tasks.forEach(context.insert)
        context.insert(profile)
        context.insert(workout)
        context.insert(metric)
        context.insert(cycle)
        logs.forEach(context.insert)
        try? context.save()

        return container
    }()
}
