import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("홈", systemImage: "house.fill")
                }

            WeightProjectionCalendarView()
                .tabItem {
                    Label("예측", systemImage: "calendar")
                }

            FoodLogView()
                .tabItem {
                    Label("식사", systemImage: "fork.knife")
                }

            ExerciseLogView()
                .tabItem {
                    Label("운동", systemImage: "figure.run")
                }

            GroupHubView()
                .tabItem {
                    Label("그룹", systemImage: "person.3.fill")
                }
        }
    }
}
