import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @ObservedObject private var appleSignIn = AppleSignInService.shared
    @State private var hasProfile = false

    var body: some View {
        Group {
            if !appleSignIn.isSignedIn {
                SignInView()
            } else if profiles.isEmpty && !hasProfile {
                OnboardingView(hasProfile: $hasProfile)
            } else {
                MainTabView()
            }
        }
        .task {
            await appleSignIn.refreshSession()
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            UserProfile.self,
            FoodEntry.self,
            ExerciseEntry.self,
            FitnessGroup.self,
            GroupDailySummary.self
        ], inMemory: true)
}
