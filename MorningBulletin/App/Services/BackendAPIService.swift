import Foundation

// MARK: - Backend API Service

class BackendAPIService {
    private let baseURL = APIConfiguration.backendBaseURL

    // MARK: - User Management

    /// Fetches user details from the backend
    func fetchUserDetails(userId: String) async throws -> UserDetailsResponse {
        let url = URL(string: "\(baseURL)/admin/users/\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.fetchBulletinFailed
        }

        let result = try JSONDecoder().decode(UserDetailsResponse.self, from: data)
        return result
    }

    /// Creates a new user on the backend
    func createUser(email: String, name: String, timezone: String, bulletinTime: String, tone: String, hosts: [[String: String]], blocks: [[String: Any]]) async throws -> String {
        let url = URL(string: "\(baseURL)/users")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "email": email,
            "name": name,
            "timezone": timezone,
            "bulletin_time": bulletinTime,
            "tone": tone,
            "hosts": hosts,
            "blocks": blocks
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.createUserFailed
        }

        let result = try JSONDecoder().decode(CreateUserResponse.self, from: data)
        return result.userId
    }

    /// Updates user's name and email
    func updateUserProfile(userId: String, name: String, email: String) async throws {
        let url = URL(string: "\(baseURL)/users/\(userId)/profile")!

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "name": name,
            "email": email
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.updateUserFailed
        }
    }

    // MARK: - Bulletin Management

    /// Fetches bulletin for a specific date
    func fetchBulletinForDate(userId: String, date: Date) async throws -> BulletinResponse? {
        // Format date as YYYY-MM-DD
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withFullDate]
        let dateString = dateFormatter.string(from: date)

        let url = URL(string: "\(baseURL)/users/\(userId)/bulletins/\(dateString)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendAPIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw BackendAPIError.fetchBulletinFailed
        }

        let result = try JSONDecoder().decode(BulletinResponse.self, from: data)

        // Return nil for "none" or "future" status
        if result.status == "none" || result.status == "future" {
            return nil
        }

        return result
    }

    /// Fetches today's bulletin for a user (convenience method)
    func fetchTodayBulletin(userId: String) async throws -> BulletinResponse? {
        return try await fetchBulletinForDate(userId: userId, date: Date())
    }

    /// Generates today's bulletin for a user
    func generateTodayBulletin(userId: String, latitude: Double? = nil, longitude: Double? = nil) async throws -> BulletinResponse {
        let url = URL(string: "\(baseURL)/users/\(userId)/generate-today")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Include coordinates in request body if provided
        var body: [String: Any] = [:]
        if let lat = latitude, let lon = longitude {
            body["latitude"] = lat
            body["longitude"] = lon
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.generateBulletinFailed
        }

        let result = try JSONDecoder().decode(GenerateBulletinResponse.self, from: data)

        return BulletinResponse(
            status: "ok",
            bulletinId: result.bulletinId,
            blocks: result.blocks,
            script: result.script
        )
    }

    // MARK: - OAuth Management

    /// Checks Google OAuth connection status for a user
    func checkGoogleOAuthStatus(userId: String) async throws -> OAuthStatusResponse {
        let url = URL(string: "\(baseURL)/auth/google/status?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthCheckFailed
        }

        let result = try JSONDecoder().decode(OAuthStatusResponse.self, from: data)
        return result
    }

    /// Starts Google OAuth flow and returns the authorization URL
    func startGoogleOAuth(userId: String) async throws -> String {
        let url = URL(string: "\(baseURL)/auth/google/start?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthStartFailed
        }

        let result = try JSONDecoder().decode(OAuthStartResponse.self, from: data)
        return result.authUrl
    }

    /// Starts Gmail-specific OAuth flow and returns the authorization URL
    func startGoogleGmailOAuth(userId: String) async throws -> String {
        let url = URL(string: "\(baseURL)/auth/google-gmail/start?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthStartFailed
        }

        let result = try JSONDecoder().decode(OAuthStartResponse.self, from: data)
        return result.authUrl
    }

    /// Starts Calendar-specific OAuth flow and returns the authorization URL
    func startGoogleCalendarOAuth(userId: String) async throws -> String {
        let url = URL(string: "\(baseURL)/auth/google-calendar/start?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthStartFailed
        }

        let result = try JSONDecoder().decode(OAuthStartResponse.self, from: data)
        return result.authUrl
    }

    /// Checks Gmail-specific OAuth connection status for a user
    func checkGoogleGmailStatus(userId: String) async throws -> OAuthStatusResponse {
        let url = URL(string: "\(baseURL)/auth/google-gmail/status?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthCheckFailed
        }

        let result = try JSONDecoder().decode(OAuthStatusResponse.self, from: data)
        return result
    }

    /// Checks Calendar-specific OAuth connection status for a user
    func checkGoogleCalendarStatus(userId: String) async throws -> OAuthStatusResponse {
        let url = URL(string: "\(baseURL)/auth/google-calendar/status?user_id=\(userId)")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.oauthCheckFailed
        }

        let result = try JSONDecoder().decode(OAuthStatusResponse.self, from: data)
        return result
    }

    // MARK: - Block Management

    /// Fetches all blocks for a user with their current status
    func fetchUserBlocks(userId: String) async throws -> UserBlocksResponse {
        let url = URL(string: "\(baseURL)/users/\(userId)/blocks")!

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.fetchBlocksFailed
        }

        let result = try JSONDecoder().decode(UserBlocksResponse.self, from: data)
        return result
    }

    /// Updates the enabled status of a specific block
    func updateBlockStatus(userId: String, blockId: String, enabled: Bool) async throws {
        let url = URL(string: "\(baseURL)/users/\(userId)/blocks/\(blockId)?enabled=\(enabled)")!

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendAPIError.updateBlockFailed
        }
    }
}

// MARK: - Response Models

private struct CreateUserResponse: Codable {
    let userId: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
    }
}

struct BulletinResponse: Codable {
    let status: String
    let bulletinId: String?
    let blocks: [[String: Any]]?
    let script: String?

    enum CodingKeys: String, CodingKey {
        case status
        case bulletinId = "bulletin_id"
        case blocks
        case script
    }

    init(from decoder: Decoder) throws {
        // Decode simple format from backend: {status, bulletin_id, blocks, script}
        let container = try decoder.container(keyedBy: CodingKeys.self)

        status = try container.decode(String.self, forKey: .status)
        bulletinId = try container.decodeIfPresent(String.self, forKey: .bulletinId)
        script = try container.decodeIfPresent(String.self, forKey: .script)

        // Decode blocks as array of dictionaries
        if let blocksArray = try? container.decode([[String: AnyCodable]].self, forKey: .blocks) {
            blocks = blocksArray.map { dict in
                dict.mapValues { $0.value }
            }
        } else {
            blocks = nil
        }
    }

    init(status: String, bulletinId: String?, blocks: [[String: Any]]?, script: String?) {
        self.status = status
        self.bulletinId = bulletinId
        self.blocks = blocks
        self.script = script
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(bulletinId, forKey: .bulletinId)
        try container.encodeIfPresent(script, forKey: .script)
        // Blocks encoding omitted as it contains Any types
    }
}

private struct GenerateBulletinResponse: Codable {
    let status: String
    let bulletinId: String
    let blocks: [[String: Any]]
    let script: String

    enum CodingKeys: String, CodingKey {
        case status
        case bulletinId = "bulletin_id"
        case blocks
        case script
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decode(String.self, forKey: .status)
        bulletinId = try container.decode(String.self, forKey: .bulletinId)
        script = try container.decode(String.self, forKey: .script)

        // Decode blocks as array of dictionaries
        let blocksArray = try container.decode([[String: AnyCodable]].self, forKey: .blocks)
        blocks = blocksArray.map { dict in
            dict.mapValues { $0.value }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(status, forKey: .status)
        try container.encode(bulletinId, forKey: .bulletinId)
        try container.encode(script, forKey: .script)
        // Encode blocks by converting to AnyCodable
        let encodableBlocks = blocks.map { dict in
            dict.mapValues { AnyCodable($0) }
        }
        try container.encode(encodableBlocks, forKey: .blocks)
    }
}

// Helper for decoding Any types
private struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dictionary = try? container.decode([String: AnyCodable].self) {
            value = dictionary.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dictionary as [String: Any]:
            try container.encode(dictionary.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

// MARK: - User Details Response

struct UserDetailsResponse: Codable {
    let id: String
    let email: String
    let name: String
    let timezone: String
    let bulletinTime: String
    let tone: String

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case timezone
        case bulletinTime = "bulletin_time"
        case tone
    }
}

// MARK: - OAuth Response Models

struct OAuthStatusResponse: Codable {
    let connected: Bool
    let accountEmail: String?
    let scopes: [String]?
    let isExpired: Bool?

    enum CodingKeys: String, CodingKey {
        case connected
        case accountEmail = "account_email"
        case scopes
        case isExpired = "is_expired"
    }
}

private struct OAuthStartResponse: Codable {
    let authUrl: String

    enum CodingKeys: String, CodingKey {
        case authUrl = "auth_url"
    }
}

// MARK: - Block Response Models

struct UserBlocksResponse: Codable {
    let blocks: [BlockInfo]
    let oauthConnected: Bool
    let oauthExpired: Bool

    enum CodingKeys: String, CodingKey {
        case blocks
        case oauthConnected = "oauth_connected"
        case oauthExpired = "oauth_expired"
    }
}

struct BlockInfo: Codable, Identifiable {
    let id: String
    let type: String
    let position: Int
    let enabled: Bool
    let prompt: String?
    let status: String
    let requiresConnection: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case position
        case enabled
        case prompt
        case status
        case requiresConnection = "requires_connection"
    }
}

// MARK: - Backend API Error

enum BackendAPIError: LocalizedError {
    case createUserFailed
    case fetchBulletinFailed
    case generateBulletinFailed
    case invalidResponse
    case oauthCheckFailed
    case oauthStartFailed
    case fetchBlocksFailed
    case updateBlockFailed
    case updateUserFailed

    var errorDescription: String? {
        switch self {
        case .createUserFailed:
            return "Failed to create user on backend"
        case .fetchBulletinFailed:
            return "Failed to fetch bulletin from backend"
        case .generateBulletinFailed:
            return "Failed to generate bulletin on backend"
        case .invalidResponse:
            return "Invalid response from backend"
        case .oauthCheckFailed:
            return "Failed to check OAuth status"
        case .oauthStartFailed:
            return "Failed to start OAuth flow"
        case .fetchBlocksFailed:
            return "Failed to fetch blocks from backend"
        case .updateBlockFailed:
            return "Failed to update block status"
        case .updateUserFailed:
            return "Failed to update user profile"
        }
    }
}
