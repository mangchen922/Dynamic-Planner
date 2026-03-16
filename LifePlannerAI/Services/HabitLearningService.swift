import Foundation
import SwiftData

protocol HabitEventRecording {
    func recordAcceptedSuggestion(task: PlannerTask, suggestedStart: Date, actualStart: Date?, estimatedDurationMinutes: Int, actualDurationMinutes: Int?, isWorkout: Bool, context: ModelContext) throws
    func recordRejectedSuggestion(task: PlannerTask, suggestedStart: Date, estimatedDurationMinutes: Int, isWorkout: Bool, context: ModelContext) throws
    func recordRescheduledTask(task: PlannerTask, suggestedStart: Date, newStart: Date, estimatedDurationMinutes: Int, actualDurationMinutes: Int?, isWorkout: Bool, context: ModelContext) throws
}


protocol HabitLearningServiceProtocol: HabitEventRecording {
    func updateProfileWeekly(context: ModelContext, referenceDate: Date) throws -> UserHabitProfile
}

struct HabitLearningService: HabitLearningServiceProtocol {
    func recordAcceptedSuggestion(task: PlannerTask, suggestedStart: Date, actualStart: Date?, estimatedDurationMinutes: Int, actualDurationMinutes: Int?, isWorkout: Bool = false, context: ModelContext) throws {
        try persistEvent(
            task: task,
            feedbackType: .accepted,
            suggestedStart: suggestedStart,
            actualStart: actualStart,
            estimatedDurationMinutes: estimatedDurationMinutes,
            actualDurationMinutes: actualDurationMinutes,
            isWorkout: isWorkout,
            context: context
        )
    }

    func recordRejectedSuggestion(task: PlannerTask, suggestedStart: Date, estimatedDurationMinutes: Int, isWorkout: Bool = false, context: ModelContext) throws {
        try persistEvent(
            task: task,
            feedbackType: .rejected,
            suggestedStart: suggestedStart,
            actualStart: nil,
            estimatedDurationMinutes: estimatedDurationMinutes,
            actualDurationMinutes: nil,
            isWorkout: isWorkout,
            context: context
        )
    }

    func recordRescheduledTask(task: PlannerTask, suggestedStart: Date, newStart: Date, estimatedDurationMinutes: Int, actualDurationMinutes: Int?, isWorkout: Bool = false, context: ModelContext) throws {
        try persistEvent(
            task: task,
            feedbackType: .rescheduled,
            suggestedStart: suggestedStart,
            actualStart: newStart,
            estimatedDurationMinutes: estimatedDurationMinutes,
            actualDurationMinutes: actualDurationMinutes,
            isWorkout: isWorkout,
            context: context
        )
    }

    func updateProfileWeekly(context: ModelContext, referenceDate: Date = .now) throws -> UserHabitProfile {
        let calendar = Calendar.current
        let weekStart = calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate

        let eventDescriptor = FetchDescriptor<HabitLearningEvent>(
            predicate: #Predicate { event in
                event.date >= weekStart && event.date <= referenceDate
            }
        )
        let events = try context.fetch(eventDescriptor)

        let profile = try fetchOrCreateProfile(context: context)
        guard !events.isEmpty else { return profile }

        profile.preferredFocusHours = inferPreferredFocusHours(from: events, fallback: profile.preferredFocusHours)
        profile.preferredWorkoutHours = inferPreferredWorkoutHours(from: events, fallback: profile.preferredWorkoutHours)
        profile.averageTaskDurationAdjustment = inferDurationAdjustment(from: events, previous: profile.averageTaskDurationAdjustment)
        profile.categoryTimePreference = inferCategoryTimePreference(from: events, fallback: profile.categoryTimePreference)
        profile.updatedAt = referenceDate

        try context.save()
        return profile
    }


    private func persistEvent(
        task: PlannerTask,
        feedbackType: SuggestionFeedbackType,
        suggestedStart: Date,
        actualStart: Date?,
        estimatedDurationMinutes: Int,
        actualDurationMinutes: Int?,
        isWorkout: Bool,
        context: ModelContext
    ) throws {
        let event = HabitLearningEvent(
            taskCategory: task.category,
            taskEnergyRequired: task.energyRequired,
            suggestedStartHour: Calendar.current.component(.hour, from: suggestedStart),
            actualStartHour: actualStart.map { Calendar.current.component(.hour, from: $0) },
            estimatedDurationMinutes: estimatedDurationMinutes,
            actualDurationMinutes: actualDurationMinutes,
            feedbackType: feedbackType,
            isWorkout: isWorkout
        )

        context.insert(event)
        try context.save()
    }

    private func fetchOrCreateProfile(context: ModelContext) throws -> UserHabitProfile {
        let profileDescriptor = FetchDescriptor<UserHabitProfile>()
        if let existing = try context.fetch(profileDescriptor).first {
            return existing
        }

        let profile = UserHabitProfile()
        context.insert(profile)
        try context.save()
        return profile
    }

    private func inferPreferredFocusHours(from events: [HabitLearningEvent], fallback: [Int]) -> [Int] {
        let focusCandidates = events.filter {
            $0.feedbackType == .accepted && !$0.isWorkout && $0.taskEnergyRequired >= 4
        }

        let topHours = topHoursByFrequency(from: focusCandidates.compactMap { $0.actualStartHour ?? $0.suggestedStartHour }, limit: 3)
        return topHours.isEmpty ? fallback : topHours
    }

    private func inferPreferredWorkoutHours(from events: [HabitLearningEvent], fallback: [Int]) -> [Int] {
        let workoutCandidates = events.filter { $0.isWorkout && ($0.feedbackType == .accepted || $0.feedbackType == .rescheduled) }
        let preferred = topHoursByFrequency(from: workoutCandidates.compactMap { $0.actualStartHour ?? $0.suggestedStartHour }, limit: 2)
        return preferred.isEmpty ? fallback : preferred
    }

    private func inferDurationAdjustment(from events: [HabitLearningEvent], previous: Double) -> Double {
        let durationSamples = events.compactMap { event -> Double? in
            guard let actual = event.actualDurationMinutes else { return nil }
            return Double(actual) / Double(event.estimatedDurationMinutes)
        }

        guard !durationSamples.isEmpty else { return previous }

        let weeklyAverage = durationSamples.reduce(0, +) / Double(durationSamples.count)
        // Smooth updates to avoid abrupt week-to-week jumps.
        return (previous * 0.6) + (weeklyAverage * 0.4)
    }

    private func inferCategoryTimePreference(
        from events: [HabitLearningEvent],
        fallback: [TaskCategory: [Int]]
    ) -> [TaskCategory: [Int]] {
        var result = fallback

        for category in TaskCategory.allCases {
            let categoryEvents = events.filter {
                $0.taskCategory == category && ($0.feedbackType == .accepted || $0.feedbackType == .rescheduled)
            }

            let preferredHours = topHoursByFrequency(
                from: categoryEvents.compactMap { $0.actualStartHour ?? $0.suggestedStartHour },
                limit: 3
            )

            if !preferredHours.isEmpty {
                result[category] = preferredHours
            }
        }

        return result
    }

    private func topHoursByFrequency(from hours: [Int], limit: Int) -> [Int] {
        let counts = Dictionary(hours.map { (min(max($0, 0), 23), 1) }, uniquingKeysWith: +)
        return counts
            .sorted { lhs, rhs in
                if lhs.value == rhs.value {
                    return lhs.key < rhs.key
                }
                return lhs.value > rhs.value
            }
            .prefix(limit)
            .map(\.key)
    }
}
