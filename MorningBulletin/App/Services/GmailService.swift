import Foundation

// MARK: - Gmail Service
class GmailService {
    private let authService: GoogleAuthService

    init(authService: GoogleAuthService) {
        self.authService = authService
    }

    // MARK: - Fetch Recent Emails
    func fetchRecentEmails(maxResults: Int = 10) async throws -> [EmailSummary] {
        guard let accessToken = await authService.getAccessToken() else {
            throw GmailError.notAuthenticated
        }

        // First, get the list of message IDs
        var components = URLComponents(string: "https://gmail.googleapis.com/gmail/v1/users/me/messages")!
        components.queryItems = [
            URLQueryItem(name: "maxResults", value: "\(maxResults)"),
            URLQueryItem(name: "q", value: "in:inbox is:unread")
        ]

        guard let listURL = components.url else {
            throw GmailError.invalidURL
        }

        var listRequest = URLRequest(url: listURL)
        listRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (listData, listResponse) = try await URLSession.shared.data(for: listRequest)

        guard let httpResponse = listResponse as? HTTPURLResponse else {
            throw GmailError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            try await authService.refreshTokenIfNeeded()
            return try await fetchRecentEmails(maxResults: maxResults)
        }

        guard httpResponse.statusCode == 200 else {
            throw GmailError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let messageList = try JSONDecoder().decode(GmailMessageList.self, from: listData)

        // Fetch details for each message
        var emails: [EmailSummary] = []

        for message in messageList.messages ?? [] {
            do {
                let email = try await fetchMessageDetails(messageId: message.id, accessToken: accessToken)
                emails.append(email)
            } catch {
                print("Failed to fetch message \(message.id): \(error)")
                continue
            }
        }

        return emails
    }

    // MARK: - Fetch Important Emails
    func fetchImportantEmails(maxResults: Int = 5) async throws -> [EmailSummary] {
        guard let accessToken = await authService.getAccessToken() else {
            throw GmailError.notAuthenticated
        }

        var components = URLComponents(string: "https://gmail.googleapis.com/gmail/v1/users/me/messages")!
        components.queryItems = [
            URLQueryItem(name: "maxResults", value: "\(maxResults)"),
            URLQueryItem(name: "q", value: "is:important is:unread")
        ]

        guard let listURL = components.url else {
            throw GmailError.invalidURL
        }

        var listRequest = URLRequest(url: listURL)
        listRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (listData, listResponse) = try await URLSession.shared.data(for: listRequest)

        guard let httpResponse = listResponse as? HTTPURLResponse else {
            throw GmailError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            try await authService.refreshTokenIfNeeded()
            return try await fetchImportantEmails(maxResults: maxResults)
        }

        guard httpResponse.statusCode == 200 else {
            throw GmailError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let messageList = try JSONDecoder().decode(GmailMessageList.self, from: listData)

        var emails: [EmailSummary] = []

        for message in messageList.messages ?? [] {
            do {
                let email = try await fetchMessageDetails(messageId: message.id, accessToken: accessToken)
                emails.append(email)
            } catch {
                print("Failed to fetch message \(message.id): \(error)")
                continue
            }
        }

        return emails
    }

    // MARK: - Fetch Message Details
    private func fetchMessageDetails(messageId: String, accessToken: String) async throws -> EmailSummary {
        let url = URL(string: "https://gmail.googleapis.com/gmail/v1/users/me/messages/\(messageId)?format=full")!

        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw GmailError.invalidResponse
        }

        let message = try JSONDecoder().decode(GmailMessage.self, from: data)

        // Extract headers
        let headers = message.payload.headers
        let from = headers.first(where: { $0.name.lowercased() == "from" })?.value ?? "Unknown Sender"
        let subject = headers.first(where: { $0.name.lowercased() == "subject" })?.value ?? "No Subject"
        let dateString = headers.first(where: { $0.name.lowercased() == "date" })?.value ?? ""

        // Parse date
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        let receivedDate = dateFormatter.date(from: dateString) ?? Date()

        // Extract snippet (preview text)
        let snippet = message.snippet ?? ""

        // Check if important
        let isImportant = message.labelIds?.contains("IMPORTANT") ?? false

        // Clean up sender name (remove email address)
        let cleanFrom: String
        if let nameMatch = from.range(of: "(.+?)\\s*<", options: .regularExpression) {
            cleanFrom = String(from[nameMatch]).trimmingCharacters(in: CharacterSet(charactersIn: " <"))
        } else {
            cleanFrom = from.components(separatedBy: "@").first ?? from
        }

        return EmailSummary(
            from: cleanFrom,
            subject: subject,
            snippet: snippet,
            receivedDate: receivedDate,
            isImportant: isImportant
        )
    }
}

// MARK: - Gmail Response Models
private struct GmailMessageList: Codable {
    let messages: [GmailMessageReference]?
}

private struct GmailMessageReference: Codable {
    let id: String
    let threadId: String
}

private struct GmailMessage: Codable {
    let id: String
    let threadId: String
    let labelIds: [String]?
    let snippet: String?
    let payload: GmailPayload
}

private struct GmailPayload: Codable {
    let headers: [GmailHeader]
    let body: GmailBody?
    let parts: [GmailPart]?
}

private struct GmailHeader: Codable {
    let name: String
    let value: String
}

private struct GmailBody: Codable {
    let data: String?
    let size: Int
}

private struct GmailPart: Codable {
    let mimeType: String
    let body: GmailBody?
}

// MARK: - Gmail Error
enum GmailError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case invalidResponse
    case requestFailed(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated with Google"
        case .invalidURL:
            return "Invalid Gmail URL"
        case .invalidResponse:
            return "Invalid response from Gmail API"
        case .requestFailed(let statusCode):
            return "Gmail request failed with status code: \(statusCode)"
        }
    }
}
