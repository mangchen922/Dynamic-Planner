import Foundation

struct CategorySummary: Identifiable {
    let id = UUID()
    let category: TaskCategory
    let minutes: Int

    var hours: Double { Double(minutes) / 60.0 }
}

struct DailyActivitySummary: Identifiable {
    let id = UUID()
    let date: Date
    let minutes: Int

    var hours: Double { Double(minutes) / 60.0 }
}

@MainActor
final class StatsViewModel: ObservableObject {
    @Published var weeklyCategorySummary: [CategorySummary] = []
    @Published var weeklyDailySummary: [DailyActivitySummary] = []
    @Published var totalWeeklyMinutes: Int = 0

    func computeWeeklyStats(from logs: [TaskTimeLog], referenceDate: Date = .now) {
        let calendar = Calendar.current
        let weekStart = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: referenceDate)) ?? referenceDate

        let weeklyLogs = logs.filter { $0.date >= weekStart }
        totalWeeklyMinutes = weeklyLogs.reduce(0) { $0 + $1.actualDurationMinutes }

        let groupedByCategory = Dictionary(grouping: weeklyLogs, by: { $0.category })
        weeklyCategorySummary = TaskCategory.allCases.map { category in
            let minutes = groupedByCategory[category, default: []].reduce(0) { $0 + $1.actualDurationMinutes }
            return CategorySummary(category: category, minutes: minutes)
        }

        let groupedByDay = Dictionary(grouping: weeklyLogs) {
            calendar.startOfDay(for: $0.date)
        }

        weeklyDailySummary = (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else { return nil }
            let minutes = groupedByDay[day, default: []].reduce(0) { $0 + $1.actualDurationMinutes }
            return DailyActivitySummary(date: day, minutes: minutes)
        }
    }
}
