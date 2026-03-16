import Foundation
import SwiftData

enum SuggestionFeedbackType: String, Codable, CaseIterable {
    case accepted
    case rejected
    case rescheduled
}

@Model
final class HabitLearningEvent {
    var date: Date
    var taskCategory: TaskCategory
    var taskEnergyRequired: Int
    var suggestedStartHour: Int
    var actualStartHour: Int?
    var estimatedDurationMinutes: Int
    var actualDurationMinutes: Int?
    var feedbackType: SuggestionFeedbackType
    var isWorkout: Bool

    init(
        date: Date = .now,
        taskCategory: TaskCategory,
        taskEnergyRequired: Int,
        suggestedStartHour: Int,
        actualStartHour: Int? = nil,
        estimatedDurationMinutes: Int,
        actualDurationMinutes: Int? = nil,
        feedbackType: SuggestionFeedbackType,
        isWorkout: Bool = false
    ) {
        self.date = date
        self.taskCategory = taskCategory
        self.taskEnergyRequired = max(1, min(taskEnergyRequired, 5))
        self.suggestedStartHour = min(max(suggestedStartHour, 0), 23)
        self.actualStartHour = actualStartHour.map { min(max($0, 0), 23) }
        self.estimatedDurationMinutes = max(5, estimatedDurationMinutes)
        self.actualDurationMinutes = actualDurationMinutes.map { max(5, $0) }
        self.feedbackType = feedbackType
        self.isWorkout = isWorkout
    }
}
