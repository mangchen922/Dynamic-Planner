import SwiftData
import SwiftUI

struct TaskFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Milestone.deadline)])
    private var milestones: [Milestone]

    var taskToEdit: PlannerTask?

    @State private var title = ""
    @State private var category: TaskCategory = .workCareer
    @State private var priority = 3
    @State private var energyRequired = 3
    @State private var estimatedDurationMinutes = 60
    @State private var deadline: Date?
    @State private var hasDeadline = false
    @State private var selectedMilestone: Milestone?

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(TaskCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                }

                Section("Planning") {
                    Stepper("Priority: \(priority)", value: $priority, in: 1...5)
                    Stepper("Energy Required: \(energyRequired)", value: $energyRequired, in: 1...5)
                    Stepper("Duration: \(estimatedDurationMinutes) min", value: $estimatedDurationMinutes, in: 15...480, step: 15)
                    Toggle("Set Deadline", isOn: $hasDeadline.animation())

                    if hasDeadline {
                        DatePicker("Deadline", selection: Binding(
                            get: { deadline ?? .now },
                            set: { deadline = $0 }
                        ), displayedComponents: [.date, .hourAndMinute])
                    }

                    Picker("Milestone", selection: Binding(
                        get: { selectedMilestone?.persistentModelID },
                        set: { id in
                            selectedMilestone = milestones.first(where: { $0.persistentModelID == id })
                        }
                    )) {
                        Text("None").tag(PersistentIdentifier?.none)
                        ForEach(milestones) { milestone in
                            Text(milestone.title).tag(PersistentIdentifier?.some(milestone.persistentModelID))
                        }
                    }
                }
            }
            .navigationTitle(taskToEdit == nil ? "New Task" : "Edit Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTask()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear(perform: loadExistingValues)
        }
    }

    private func loadExistingValues() {
        guard let task = taskToEdit else { return }
        title = task.title
        category = task.category
        priority = task.priority
        energyRequired = task.energyRequired
        estimatedDurationMinutes = task.estimatedDurationMinutes
        deadline = task.deadline
        hasDeadline = task.deadline != nil
        selectedMilestone = task.relatedMilestone
    }

    private func saveTask() {
        if let task = taskToEdit {
            task.title = title
            task.category = category
            task.priority = priority
            task.energyRequired = energyRequired
            task.estimatedDurationMinutes = estimatedDurationMinutes
            task.deadline = hasDeadline ? deadline : nil
            task.relatedMilestone = selectedMilestone
            task.updatedAt = .now
        } else {
            let newTask = PlannerTask(
                title: title,
                category: category,
                priority: priority,
                energyRequired: energyRequired,
                estimatedDurationMinutes: estimatedDurationMinutes,
                deadline: hasDeadline ? deadline : nil,
                relatedMilestone: selectedMilestone
            )
            modelContext.insert(newTask)
        }

        try? modelContext.save()
    }
}
