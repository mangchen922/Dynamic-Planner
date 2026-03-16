import SwiftUI
import Foundation

@MainActor
final class CalendarViewModel: ObservableObject {
    @Published var events: [CalendarTimelineItem] = []
    @Published var errorMessage: String?
    @Published var permissionState: CalendarPermissionState = .notDetermined

    private let calendarService: CalendarServiceProtocol
    private let schedulerService: SchedulerServiceProtocol

    init(
        calendarService: CalendarServiceProtocol = EventKitCalendarService(),
        schedulerService: SchedulerServiceProtocol = SchedulerService()
    ) {
        self.calendarService = calendarService
        self.schedulerService = schedulerService
    }

    func load(
        morningEnergy: Int,
        tasks: [PlannerTask],
        workouts: [WorkoutVideo],
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) async {
        permissionState = await calendarService.requestAccess()

        guard permissionState == .authorized || permissionState == .writeOnly else {
            events = []
            errorMessage = "Calendar permission is required to load timeline."
            return
        }

        do {
            let dayEvents = try await calendarService.fetchTodayEvents()
            let freeBlocks = calendarService.detectFreeTimeBlocks(on: .now, events: dayEvents, workingHours: 7...22)

            let plan = schedulerService.generateDailyPlan(
                morningEnergy: morningEnergy,
                tasks: tasks,
                freeBlocks: freeBlocks,
                workouts: workouts,
                date: .now,
                cycleRecord: cycleRecord,
                habitProfile: habitProfile
            )

            var timeline: [CalendarTimelineItem] = dayEvents.map {
                CalendarTimelineItem(
                    title: $0.title,
                    subtitle: "Calendar Event",
                    startTime: $0.startDate,
                    endTime: $0.endDate,
                    tint: .gray
                )
            }

            timeline.append(contentsOf: plan.scheduledTasks.map {
                CalendarTimelineItem(
                    title: $0.task.title,
                    subtitle: "AI Task",
                    startTime: $0.startTime,
                    endTime: $0.endTime,
                    tint: $0.task.category.color
                )
            })

            if let workout = plan.scheduledWorkout {
                timeline.append(
                    CalendarTimelineItem(
                        title: workout.workout.title,
                        subtitle: "AI Workout",
                        startTime: workout.startTime,
                        endTime: workout.endTime,
                        tint: .green
                    )
                )
            }

            events = timeline.sorted { $0.startTime < $1.startTime }
            errorMessage = nil
        } catch {
            errorMessage = "Unable to load calendar timeline: \(error.localizedDescription)"
        }
    }
}

struct CalendarTimelineItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let startTime: Date
    let endTime: Date
    let tint: Color
}
