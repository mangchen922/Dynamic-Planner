import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query(sort: [SortDescriptor(\TaskTimeLog.date)])
    private var timeLogs: [TaskTimeLog]

    @StateObject private var viewModel = StatsViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Weekly Time Distribution") {
                    if viewModel.totalWeeklyMinutes == 0 {
                        ContentUnavailableView("No Activity Yet", systemImage: "chart.pie", description: Text("Complete tasks to track weekly time distribution."))
                            .listRowBackground(Color.clear)
                    } else {
                        Chart(viewModel.weeklyCategorySummary) { item in
                            SectorMark(angle: .value("Minutes", item.minutes), innerRadius: .ratio(0.55))
                                .foregroundStyle(item.category.color.gradient)
                        }
                        .frame(height: 260)
                        .cardSurface()
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)

                        ForEach(viewModel.weeklyCategorySummary) { item in
                            HStack {
                                Label(item.category.rawValue, systemImage: "circle.fill")
                                    .foregroundStyle(item.category.color)
                                Spacer()
                                Text(String(format: "%.1f h", item.hours))
                                    .foregroundStyle(.secondary)
                            }
                            .cardSurface()
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                            .listRowBackground(Color.clear)
                        }
                    }
                }

                Section("Daily Activity (Last 7 Days)") {
                    Chart(viewModel.weeklyDailySummary) { day in
                        BarMark(
                            x: .value("Day", day.date, unit: .day),
                            y: .value("Hours", day.hours)
                        )
                        .foregroundStyle(.teal.gradient)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .frame(height: 260)
                    .cardSurface()
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)

                    Text("Total this week: \(String(format: "%.1f", Double(viewModel.totalWeeklyMinutes) / 60.0)) h")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .cardSurface()
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Stats")
            .task { viewModel.computeWeeklyStats(from: timeLogs) }
            .onChange(of: timeLogs.count) { _, _ in
                viewModel.computeWeeklyStats(from: timeLogs)
            }
        }
    }
}

#Preview {
    StatsView()
        .modelContainer(PreviewData.container)
}
