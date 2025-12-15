import SwiftUI

@main
struct MorningBulletinApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            if appState.hasCompletedOnboarding {
                ImprovedBulletinView()
            } else {
                OnboardingView(hasCompletedOnboarding: $appState.hasCompletedOnboarding)
            }
        }
    }
}

// App State to manage onboarding status
class AppState: ObservableObject {
    @Published var hasCompletedOnboarding: Bool

    init() {
        // Check if user has completed onboarding
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    }
}
