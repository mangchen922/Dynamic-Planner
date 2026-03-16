import Foundation
import SwiftData

@Model
final class HealthMetricEntry {
    var date: Date
    var weightKg: Double?
    var waistCm: Double?
    var hipCm: Double?
    var thighCm: Double?

    init(date: Date = .now, weightKg: Double? = nil, waistCm: Double? = nil, hipCm: Double? = nil, thighCm: Double? = nil) {
        self.date = date
        self.weightKg = weightKg
        self.waistCm = waistCm
        self.hipCm = hipCm
        self.thighCm = thighCm
    }
}
