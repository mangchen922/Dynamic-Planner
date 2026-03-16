import Foundation
import SwiftData

@Model
final class PlannerTask {
    var title: String
    var category: TaskCategory
    var priority: Int
    var energyRequired: Int
    var estimatedDurationMinutes: Int
    var deadline: Date?
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(inverse: \Milestone.relatedTasks)
    var relatedMilestone: Milestone?

    init(
        title: String,
        category: TaskCategory,
        priority: Int,
        energyRequired: Int,
        estimatedDurationMinutes: Int,
        deadline: Date? = nil,
        isCompleted: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        relatedMilestone: Milestone? = nil
    ) {
        self.title = title
        self.category = category
        self.priority = max(1, min(priority, 5))
        self.energyRequired = max(1, min(energyRequired, 5))
        self.estimatedDurationMinutes = max(5, estimatedDurationMinutes)
        self.deadline = deadline
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.relatedMilestone = relatedMilestone
    }
}
