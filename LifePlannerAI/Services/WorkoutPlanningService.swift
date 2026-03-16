import EventKit
import Foundation

// Thin adapter retained for compatibility. Core workout intelligence now lives in SchedulerService.
protocol WorkoutPlanningServiceProtocol {
    func generateWorkoutPlan(
        morningEnergy: Int,
        workouts: [WorkoutVideo],
        calendarEvents: [EKEvent],
        existingSchedule: [ScheduledTask],
        date: Date,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> ScheduledWorkout?
}

struct WorkoutPlanningService: WorkoutPlanningServiceProtocol {
    private let scheduler: SchedulerServiceProtocol

    init(scheduler: SchedulerServiceProtocol = SchedulerService()) {
        self.scheduler = scheduler
    }

    func generateWorkoutPlan(
        morningEnergy: Int,
        workouts: [WorkoutVideo],
        calendarEvents: [EKEvent],
        existingSchedule: [ScheduledTask] = [],
        date: Date = .now,
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) -> ScheduledWorkout? {
        scheduler.generateDailyPlan(
            morningEnergy: morningEnergy,
            tasks: [],
            events: calendarEvents,
            workouts: workouts,
            date: date,
            cycleRecord: cycleRecord,
            habitProfile: habitProfile
        ).scheduledWorkout
    }
}
