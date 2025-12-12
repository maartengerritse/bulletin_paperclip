import Foundation

// MARK: - API Configuration
struct APIConfiguration {
    // MARK: - Backend API
    static let backendBaseURL = "http://127.0.0.1:8000"

    // MARK: - Google API (legacy - to be removed)
    static let googleClientID = "934457464450-krmoglsd6a024a96no41rpm17mgek7k0.apps.googleusercontent.com"
    static let googleRedirectURI = "com.googleusercontent.apps.934457464450-krmoglsd6a024a96no41rpm17mgek7k0:/oauthredirect"

    // MARK: - News API (legacy - to be removed)
    // Get your free API key from https://newsapi.org/
    static let newsAPIKey = "463b0827c59c41ce914fdc0e37d8c326"
    static let newsAPIBaseURL = "https://newsapi.org/v2"

    // MARK: - Weather API (legacy - to be removed)
    // Get your free API key from https://openweathermap.org/api
    static let weatherAPIKey = "YOUR_OPENWEATHERMAP_API_KEY"
    static let weatherAPIBaseURL = "https://api.openweathermap.org/data/2.5"

    // MARK: - Google API Scopes (legacy - to be removed)
    static let googleCalendarScope = "https://www.googleapis.com/auth/calendar.readonly"
    static let gmailScope = "https://www.googleapis.com/auth/gmail.readonly"
}
