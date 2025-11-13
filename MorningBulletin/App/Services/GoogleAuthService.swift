import Foundation
import AuthenticationServices

// MARK: - Google Auth Service
@MainActor
class GoogleAuthService: NSObject, ObservableObject {
    @Published var isAuthenticated = false
    @Published var accessToken: String?
    @Published var userEmail: String?

    private var authSession: ASWebAuthenticationSession?

    // MARK: - Token Access (thread-safe)
    nonisolated func getAccessToken() async -> String? {
        await MainActor.run {
            return self.accessToken
        }
    }

    nonisolated func checkAuthentication() async -> Bool {
        await MainActor.run {
            return self.isAuthenticated
        }
    }

    // MARK: - Sign In
    func signIn() async throws {
        let scopes = [
            APIConfiguration.googleCalendarScope,
            APIConfiguration.gmailScope
        ].joined(separator: " ")

        let scopesEncoded = scopes.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        let authURL = "https://accounts.google.com/o/oauth2/v2/auth?" +
            "client_id=\(APIConfiguration.googleClientID)" +
            "&redirect_uri=\(APIConfiguration.googleRedirectURI)" +
            "&response_type=code" +
            "&scope=\(scopesEncoded)" +
            "&access_type=offline"

        guard let url = URL(string: authURL) else {
            throw GoogleAuthError.invalidURL
        }

        return try await withCheckedThrowingContinuation { continuation in
            authSession = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: APIConfiguration.googleRedirectURI.components(separatedBy: ":").first
            ) { [weak self] callbackURL, error in
                guard let self = self else { return }

                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let callbackURL = callbackURL else {
                    continuation.resume(throwing: GoogleAuthError.noCallback)
                    return
                }

                // Extract authorization code
                guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                      let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                    continuation.resume(throwing: GoogleAuthError.noAuthCode)
                    return
                }

                Task {
                    do {
                        try await self.exchangeCodeForToken(code: code)
                        continuation.resume()
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }

            authSession?.presentationContextProvider = self
            authSession?.prefersEphemeralWebBrowserSession = false
            authSession?.start()
        }
    }

    // MARK: - Exchange Code for Token
    private func exchangeCodeForToken(code: String) async throws {
        let tokenURL = URL(string: "https://oauth2.googleapis.com/token")!

        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = "code=\(code)" +
            "&client_id=\(APIConfiguration.googleClientID)" +
            "&redirect_uri=\(APIConfiguration.googleRedirectURI)" +
            "&grant_type=authorization_code"

        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw GoogleAuthError.tokenExchangeFailed
        }

        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

        await MainActor.run {
            self.accessToken = tokenResponse.accessToken
            self.isAuthenticated = true

            // Save token securely
            UserDefaults.standard.set(tokenResponse.accessToken, forKey: "googleAccessToken")
            if let refreshToken = tokenResponse.refreshToken {
                UserDefaults.standard.set(refreshToken, forKey: "googleRefreshToken")
            }
        }
    }

    // MARK: - Sign Out
    func signOut() {
        accessToken = nil
        isAuthenticated = false
        userEmail = nil

        UserDefaults.standard.removeObject(forKey: "googleAccessToken")
        UserDefaults.standard.removeObject(forKey: "googleRefreshToken")
    }

    // MARK: - Load Saved Token
    func loadSavedToken() {
        if let savedToken = UserDefaults.standard.string(forKey: "googleAccessToken") {
            accessToken = savedToken
            isAuthenticated = true
        }
    }

    // MARK: - Refresh Token
    func refreshTokenIfNeeded() async throws {
        guard let refreshToken = UserDefaults.standard.string(forKey: "googleRefreshToken") else {
            throw GoogleAuthError.noRefreshToken
        }

        let tokenURL = URL(string: "https://oauth2.googleapis.com/token")!

        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = "refresh_token=\(refreshToken)" +
            "&client_id=\(APIConfiguration.googleClientID)" +
            "&grant_type=refresh_token"

        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw GoogleAuthError.tokenRefreshFailed
        }

        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

        await MainActor.run {
            self.accessToken = tokenResponse.accessToken
            UserDefaults.standard.set(tokenResponse.accessToken, forKey: "googleAccessToken")
        }
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding
extension GoogleAuthService: ASWebAuthenticationPresentationContextProviding {
    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // Return the first window scene's first window
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = scenes.first as? UIWindowScene
        return windowScene?.windows.first ?? ASPresentationAnchor()
    }
}

// MARK: - Token Response
private struct TokenResponse: Codable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
    }
}

// MARK: - Google Auth Error
enum GoogleAuthError: LocalizedError {
    case invalidURL
    case noCallback
    case noAuthCode
    case tokenExchangeFailed
    case tokenRefreshFailed
    case noRefreshToken

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid authentication URL"
        case .noCallback:
            return "No callback URL received"
        case .noAuthCode:
            return "No authorization code in callback"
        case .tokenExchangeFailed:
            return "Failed to exchange code for token"
        case .tokenRefreshFailed:
            return "Failed to refresh token"
        case .noRefreshToken:
            return "No refresh token available"
        }
    }
}
