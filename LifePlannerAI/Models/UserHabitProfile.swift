import Foundation
import SwiftData

@Model
final class UserHabitProfile {
    var preferredFocusHoursData: Data
    var preferredWorkoutHoursData: Data
    var averageTaskDurationAdjustment: Double
    var categoryTimePreferenceData: Data
    var updatedAt: Date

    init(
        preferredFocusHours: [Int] = [9, 10, 11],
        preferredWorkoutHours: [Int] = [18, 19],
        averageTaskDurationAdjustment: Double = 1.0,
        categoryTimePreference: [TaskCategory: [Int]] = [:],
        updatedAt: Date = .now
    ) {
        self.preferredFocusHoursData = Self.encodeHours(preferredFocusHours)
        self.preferredWorkoutHoursData = Self.encodeHours(preferredWorkoutHours)
        self.averageTaskDurationAdjustment = averageTaskDurationAdjustment
        self.categoryTimePreferenceData = Self.encodeCategoryTimePreference(categoryTimePreference)
        self.updatedAt = updatedAt
    }

    var preferredFocusHours: [Int] {
        get { Self.decodeHours(preferredFocusHoursData, fallback: [9, 10, 11]) }
        set { preferredFocusHoursData = Self.encodeHours(newValue) }
    }

    var preferredWorkoutHours: [Int] {
        get { Self.decodeHours(preferredWorkoutHoursData, fallback: [18, 19]) }
        set { preferredWorkoutHoursData = Self.encodeHours(newValue) }
    }

    var categoryTimePreference: [TaskCategory: [Int]] {
        get {
            guard let decoded = try? JSONDecoder().decode([String: [Int]].self, from: categoryTimePreferenceData) else {
                return [:]
            }

            return Dictionary(uniqueKeysWithValues: decoded.compactMap { key, value in
                TaskCategory(rawValue: key).map { ($0, value) }
            })
        }
        set {
            categoryTimePreferenceData = Self.encodeCategoryTimePreference(newValue)
        }
    }

    // Backward-compatible convenience for scheduler weighting.
    var preferredFocusHour: Int {
        preferredFocusHours.first ?? 9
    }

    var preferredWorkoutHour: Int {
        preferredWorkoutHours.first ?? 18
    }

    var categoryHourPreference: [TaskCategory: Int] {
        Dictionary(uniqueKeysWithValues: categoryTimePreference.map { category, hours in
            (category, hours.first ?? preferredFocusHour)
        })
    }

    private static func encodeHours(_ hours: [Int]) -> Data {
        let normalized = normalizeHours(hours)
        return (try? JSONEncoder().encode(normalized)) ?? Data()
    }

    private static func decodeHours(_ data: Data, fallback: [Int]) -> [Int] {
        guard let decoded = try? JSONDecoder().decode([Int].self, from: data) else {
            return normalizeHours(fallback)
        }
        return normalizeHours(decoded)
    }

    private static func normalizeHours(_ hours: [Int]) -> [Int] {
        let bounded = hours.map { min(max($0, 0), 23) }
        let unique = Array(Set(bounded)).sorted()
        return unique.isEmpty ? [9] : unique
    }

    private static func encodeCategoryTimePreference(_ value: [TaskCategory: [Int]]) -> Data {
        let map = Dictionary(uniqueKeysWithValues: value.map { ($0.key.rawValue, normalizeHours($0.value)) })
        return (try? JSONEncoder().encode(map)) ?? Data()
    }
}
