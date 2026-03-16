import Foundation
import SwiftData
import SwiftUI

@MainActor
final class TaskListViewModel: ObservableObject {
    @Published var showingAddTask = false
    @Published var editingTask: PlannerTask?

    func deleteTasks(at offsets: IndexSet, from tasks: [PlannerTask], context: ModelContext) {
        offsets.map { tasks[$0] }.forEach(context.delete)
        try? context.save()
    }

    func toggleCompletion(_ task: PlannerTask, context: ModelContext) {
        task.isCompleted.toggle()
        task.updatedAt = .now

        if task.isCompleted {
            let log = TaskTimeLog(
                date: .now,
                actualDurationMinutes: task.estimatedDurationMinutes,
                category: task.category,
                task: task
            )
            context.insert(log)
        }

        try? context.save()
    }
}
