import Foundation
import SwiftData

enum MenstrualCyclePhase: String, Codable, CaseIterable {
    case menstrual
    case follicular
    case ovulation
    case luteal
}

@Model
final class MenstrualCycleRecord {
    var cycleStartDate: Date
    var cycleLengthDays: Int

    init(cycleStartDate: Date, cycleLengthDays: Int = 28) {
        self.cycleStartDate = cycleStartDate
        self.cycleLengthDays = cycleLengthDays
    }

    func phase(on date: Date = .now) -> MenstrualCyclePhase {
        let dayOffset = Calendar.current.dateComponents([.day], from: cycleStartDate, to: date).day ?? 0
        let cycleDay = ((dayOffset % cycleLengthDays) + cycleLengthDays) % cycleLengthDays

        switch cycleDay {
        case 0...4: return .menstrual
        case 5...12: return .follicular
        case 13...16: return .ovulation
        default: return .luteal
        }
    }
}
