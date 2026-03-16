import Foundation
import SwiftData

@Model
final class Milestone {
    var title: String
    var deadline: Date

    @Relationship(deleteRule: .nullify)
    var relatedTasks: [PlannerTask]

    init(title: String, deadline: Date, relatedTasks: [PlannerTask] = []) {
        self.title = title
        self.deadline = deadline
        self.relatedTasks = relatedTasks
    }
}
