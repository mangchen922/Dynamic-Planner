import SwiftData
import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }

            TaskListView()
                .tabItem { Label("Tasks", systemImage: "checklist") }

            CalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }

            HealthView()
                .tabItem { Label("Health", systemImage: "heart.text.square.fill") }

            StatsView()
                .tabItem { Label("Stats", systemImage: "chart.bar.fill") }
        }
        .tint(.indigo)
    }
}

#Preview {
    MainTabView()
        .modelContainer(PreviewData.container)
}
