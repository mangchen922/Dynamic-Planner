import SwiftData
import SwiftUI

struct HealthMetricFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var weight = ""
    @State private var waist = ""
    @State private var hip = ""
    @State private var thigh = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Weight (kg)", text: $weight)
                    .keyboardType(.decimalPad)
                TextField("Waist (cm)", text: $waist)
                    .keyboardType(.decimalPad)
                TextField("Hip (cm)", text: $hip)
                    .keyboardType(.decimalPad)
                TextField("Thigh (cm)", text: $thigh)
                    .keyboardType(.decimalPad)
            }
            .navigationTitle("Add Metrics")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let entry = HealthMetricEntry(
                            date: .now,
                            weightKg: Double(weight),
                            waistCm: Double(waist),
                            hipCm: Double(hip),
                            thighCm: Double(thigh)
                        )
                        modelContext.insert(entry)
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
        }
    }
}
