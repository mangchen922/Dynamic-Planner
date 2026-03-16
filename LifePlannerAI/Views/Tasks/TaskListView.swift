import SwiftData
import SwiftUI

struct TaskListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\PlannerTask.priority, order: .reverse), SortDescriptor(\PlannerTask.createdAt)])
    private var tasks: [PlannerTask]

    @StateObject private var viewModel = TaskListViewModel()

    var body: some View {
        NavigationStack {
            List {
                ForEach(tasks) { task in
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            viewModel.toggleCompletion(task, context: modelContext)
                        } label: {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(task.isCompleted ? .green : .secondary)
                                .font(.title3)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 8) {
                            Text(task.title)
                                .font(.headline)
                                .strikethrough(task.isCompleted)

                            HStack {
                                Text(task.category.rawValue)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(task.category.color.opacity(0.15))
                                    .foregroundStyle(task.category.color)
                                    .clipShape(Capsule())

                                Text("P\(task.priority) • E\(task.energyRequired) • \(task.estimatedDurationMinutes)m")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if let deadline = task.deadline {
                                Text("Due: \(deadline.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .cardSurface()
                    .contentShape(Rectangle())
                    .onTapGesture { viewModel.editingTask = task }
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                }
                .onDelete { offsets in
                    viewModel.deleteTasks(at: offsets, from: tasks, context: modelContext)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.showingAddTask = true
                    } label: {
                        Label("Add Task", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingAddTask) {
                TaskFormView()
            }
            .sheet(item: $viewModel.editingTask) { task in
                TaskFormView(taskToEdit: task)
            }
        }
    }
}

#Preview {
    TaskListView()
        .modelContainer(PreviewData.container)
}
