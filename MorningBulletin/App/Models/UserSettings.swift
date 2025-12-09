import Foundation
import SwiftUI

// MARK: - User Settings
class UserSettings: ObservableObject {
    @Published var name: String
    @Published var email: String
    @Published var preferredUnits: TemperatureUnit
    @Published var notificationsEnabled: Bool
    @Published var dailyBulletinTime: Date
    @Published var hasCompletedOnboarding: Bool
    @Published var backgroundColor: BackgroundColor

    enum TemperatureUnit: String, Codable, CaseIterable {
        case celsius = "Celsius (°C)"
        case fahrenheit = "Fahrenheit (°F)"
    }

    enum BackgroundColor: String, Codable, CaseIterable {
        case newspaper = "Newspaper"
        case lightGrey = "Light Grey"

        var color: Color {
            switch self {
            case .newspaper:
                return Color(red: 0.984, green: 0.969, blue: 0.953) // FBF7F3
            case .lightGrey:
                return Color(red: 0.957, green: 0.957, blue: 0.961) // F4F4F5
            }
        }
    }

    init() {
        // Load from UserDefaults or set defaults
        self.name = UserDefaults.standard.string(forKey: "userName") ?? ""
        self.email = UserDefaults.standard.string(forKey: "userEmail") ?? ""
        self.preferredUnits = TemperatureUnit(rawValue: UserDefaults.standard.string(forKey: "preferredUnits") ?? "") ?? .celsius
        self.notificationsEnabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        self.backgroundColor = BackgroundColor(rawValue: UserDefaults.standard.string(forKey: "backgroundColor") ?? "") ?? .newspaper

        // Default bulletin time: 7:00 AM
        if let savedTime = UserDefaults.standard.object(forKey: "dailyBulletinTime") as? Date {
            self.dailyBulletinTime = savedTime
        } else {
            var components = DateComponents()
            components.hour = 7
            components.minute = 0
            self.dailyBulletinTime = Calendar.current.date(from: components) ?? Date()
        }
    }

    func save() {
        UserDefaults.standard.set(name, forKey: "userName")
        UserDefaults.standard.set(email, forKey: "userEmail")
        UserDefaults.standard.set(preferredUnits.rawValue, forKey: "preferredUnits")
        UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
        UserDefaults.standard.set(dailyBulletinTime, forKey: "dailyBulletinTime")
        UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set(backgroundColor.rawValue, forKey: "backgroundColor")
    }
}
