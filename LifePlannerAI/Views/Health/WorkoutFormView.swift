import SwiftData
import SwiftUI

struct WorkoutFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var workoutToEdit: WorkoutVideo?

    @State private var title = ""
    @State private var videoLink = ""
    @State private var durationMinutes = 30
    @State private var difficultyLevel = 3
    @State private var energyRequired = 3

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                TextField("Video URL", text: $videoLink)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Stepper("Duration: \(durationMinutes) min", value: $durationMinutes, in: 5...180, step: 5)
                Stepper("Difficulty: \(difficultyLevel)", value: $difficultyLevel, in: 1...5)
                Stepper("Energy Required: \(energyRequired)", value: $energyRequired, in: 1...5)
            }
            .navigationTitle(workoutToEdit == nil ? "New Workout" : "Edit Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let workoutToEdit {
                            workoutToEdit.title = title
                            workoutToEdit.videoLink = videoLink
                            workoutToEdit.durationMinutes = durationMinutes
                            workoutToEdit.difficultyLevel = difficultyLevel
                            workoutToEdit.energyRequired = energyRequired
                        } else {
                            modelContext.insert(
                                WorkoutVideo(
                                    title: title,
                                    videoLink: videoLink,
                                    durationMinutes: durationMinutes,
                                    difficultyLevel: difficultyLevel,
                                    energyRequired: energyRequired
                                )
                            )
                        }
                        try? modelContext.save()
                        dismiss()
                    }
                    .disabled(title.isEmpty || videoLink.isEmpty)
                }
            }
            .onAppear {
                guard let workoutToEdit else { return }
                title = workoutToEdit.title
                videoLink = workoutToEdit.videoLink
                durationMinutes = workoutToEdit.durationMinutes
                difficultyLevel = workoutToEdit.difficultyLevel
                energyRequired = workoutToEdit.energyRequired
            }
        }
    }
}
