import EventKit
import Foundation
import SwiftData

struct SuggestedTaskItem: Identifiable {
    enum Status {
        case pending
        case accepted
        case rejected
    }

    let id: UUID
    let scheduledTask: ScheduledTask
    var status: Status
}

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var selectedMorningEnergy = 3
    @Published var dailyPlan: DailyPlan?
    @Published var suggestions: [SuggestedTaskItem] = []
    @Published var errorMessage: String?
    @Published var calendarPermission: CalendarPermissionState = .notDetermined
    @Published var writeAcceptedTasksToCalendar = false

    private let calendarService: CalendarServiceProtocol
    private let schedulerService: SchedulerServiceProtocol
    private let habitLearningService: HabitLearningServiceProtocol

    init(
        calendarService: CalendarServiceProtocol = EventKitCalendarService(),
        schedulerService: SchedulerServiceProtocol = SchedulerService(),
        habitLearningService: HabitLearningServiceProtocol = HabitLearningService()
    ) {
        self.calendarService = calendarService
        self.schedulerService = schedulerService
        self.habitLearningService = habitLearningService
    }

    var remainingAvailableMinutes: Int {
        dailyPlan?.freeBlocks.reduce(0, { $0 + $1.durationMinutes }) ?? 0
    }

    func saveEnergy(date: Date = .now, context: ModelContext) {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let descriptor = FetchDescriptor<DailyEnergyEntry>(predicate: #Predicate { $0.date == startOfDay })

        if let existing = try? context.fetch(descriptor).first {
            existing.morningEnergyLevel = selectedMorningEnergy
        } else {
            context.insert(DailyEnergyEntry(date: date, morningEnergyLevel: selectedMorningEnergy))
        }

        try? context.save()
    }

    func loadSuggestions(
        tasks: [PlannerTask],
        workouts: [WorkoutVideo],
        cycleRecord: MenstrualCycleRecord?,
        habitProfile: UserHabitProfile?
    ) async {
        calendarPermission = await calendarService.requestAccess()

        guard calendarPermission == .authorized || calendarPermission == .writeOnly else {
            dailyPlan = schedulerService.generateDailyPlan(
                morningEnergy: selectedMorningEnergy,
                tasks: tasks,
                freeBlocks: [],
                workouts: workouts,
                date: .now,
                cycleRecord: cycleRecord,
                habitProfile: habitProfile
            )
            suggestions = []
            errorMessage = "Calendar permission is required to read events and generate time-block-aware suggestions."
            return
        }

        do {
            let events = try await calendarService.fetchTodayEvents()
            let freeBlocks = calendarService.detectFreeTimeBlocks(on: .now, events: events, workingHours: 7...22)

            let plan = schedulerService.generateDailyPlan(
                morningEnergy: selectedMorningEnergy,
                tasks: tasks,
                freeBlocks: freeBlocks,
                workouts: workouts,
                date: .now,
                cycleRecord: cycleRecord,
                habitProfile: habitProfile
            )

            dailyPlan = plan
            suggestions = plan.scheduledTasks.map {
                SuggestedTaskItem(id: $0.id, scheduledTask: $0, status: .pending)
            }
            errorMessage = nil
        } catch {
            errorMessage = "Unable to load calendar events: \(error.localizedDescription)"
        }
    }

    func acceptSuggestion(_ suggestionID: UUID, context: ModelContext) {
        updateSuggestionStatus(suggestionID, status: .accepted)
        recordFeedback(for: suggestionID, feedback: .accepted, context: context)

        guard writeAcceptedTasksToCalendar, let suggestion = suggestions.first(where: { $0.id == suggestionID }) else { return }
        Task {
            do {
                try await calendarService.writeScheduledTaskToCalendar(
                    suggestion.scheduledTask,
                    notes: "Accepted from LifePlannerAI suggestions."
                )
            } catch {
                await MainActor.run {
                    self.errorMessage = "Unable to write accepted task to calendar: \(error.localizedDescription)"
                }
            }
        }
    }

    func rejectSuggestion(_ suggestionID: UUID, context: ModelContext) {
        updateSuggestionStatus(suggestionID, status: .rejected)
        recordFeedback(for: suggestionID, feedback: .rejected, context: context)
    }

    func editSuggestion(_ suggestionID: UUID, context: ModelContext) {
        guard let index = suggestions.firstIndex(where: { $0.id == suggestionID }) else { return }
        let suggestion = suggestions[index].scheduledTask
        let newStart = Calendar.current.date(byAdding: .minute, value: 15, to: suggestion.startTime) ?? suggestion.startTime

        do {
            try habitLearningService.recordRescheduledTask(
                task: suggestion.task,
                suggestedStart: suggestion.startTime,
                newStart: newStart,
                estimatedDurationMinutes: suggestion.durationMinutes,
                actualDurationMinutes: nil,
                isWorkout: false,
                context: context
            )
        } catch {
            errorMessage = "Unable to record edit feedback: \(error.localizedDescription)"
        }
    }

    private func updateSuggestionStatus(_ id: UUID, status: SuggestedTaskItem.Status) {
        guard let index = suggestions.firstIndex(where: { $0.id == id }) else { return }
        suggestions[index].status = status
    }

    private func recordFeedback(for suggestionID: UUID, feedback: SuggestionFeedbackType, context: ModelContext) {
        guard let suggestion = suggestions.first(where: { $0.id == suggestionID }) else { return }

        do {
            switch feedback {
            case .accepted:
                try habitLearningService.recordAcceptedSuggestion(
                    task: suggestion.scheduledTask.task,
                    suggestedStart: suggestion.scheduledTask.startTime,
                    actualStart: suggestion.scheduledTask.startTime,
                    estimatedDurationMinutes: suggestion.scheduledTask.durationMinutes,
                    actualDurationMinutes: suggestion.scheduledTask.durationMinutes,
                    isWorkout: false,
                    context: context
                )
            case .rejected:
                try habitLearningService.recordRejectedSuggestion(
                    task: suggestion.scheduledTask.task,
                    suggestedStart: suggestion.scheduledTask.startTime,
                    estimatedDurationMinutes: suggestion.scheduledTask.durationMinutes,
                    isWorkout: false,
                    context: context
                )
            case .rescheduled:
                break
            }
        } catch {
            errorMessage = "Unable to record feedback: \(error.localizedDescription)"
        }
    }
}
