import Foundation
import SwiftData

@Model
final class DailyEnergyEntry {
    var date: Date
    var morningEnergyLevel: Int

    init(date: Date = .now, morningEnergyLevel: Int) {
        self.date = Calendar.current.startOfDay(for: date)
        self.morningEnergyLevel = max(1, min(morningEnergyLevel, 5))
    }
}
