import Foundation
import SwiftData

@Model
final class TaskTimeLog {
    var date: Date
    var actualDurationMinutes: Int
    var category: TaskCategory

    @Relationship(deleteRule: .nullify)
    var task: PlannerTask?

    init(date: Date = .now, actualDurationMinutes: Int, category: TaskCategory, task: PlannerTask? = nil) {
        self.date = date
        self.actualDurationMinutes = max(1, actualDurationMinutes)
        self.category = category
        self.task = task
    }
}
