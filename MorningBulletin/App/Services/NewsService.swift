import Foundation

// MARK: - News Service
class NewsService {
    // MARK: - Fetch Top Headlines
    func fetchTopHeadlines(country: String = "us", maxResults: Int = 10) async throws -> [NewsArticle] {
        var components = URLComponents(string: "\(APIConfiguration.newsAPIBaseURL)/top-headlines")!
        components.queryItems = [
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "pageSize", value: "\(maxResults)"),
            URLQueryItem(name: "apiKey", value: APIConfiguration.newsAPIKey)
        ]

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NewsError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw NewsError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let newsResponse = try JSONDecoder().decode(NewsAPIResponse.self, from: data)

        return newsResponse.articles.map { article in
            NewsArticle(
                title: article.title,
                summary: article.description ?? article.content ?? "No description available",
                source: article.source.name,
                publishedDate: parseDate(article.publishedAt),
                category: "General"
            )
        }
    }

    // MARK: - Fetch Headlines by Category
    func fetchHeadlinesByCategory(category: NewsCategory, country: String = "us", maxResults: Int = 10) async throws -> [NewsArticle] {
        var components = URLComponents(string: "\(APIConfiguration.newsAPIBaseURL)/top-headlines")!
        components.queryItems = [
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "category", value: category.rawValue),
            URLQueryItem(name: "pageSize", value: "\(maxResults)"),
            URLQueryItem(name: "apiKey", value: APIConfiguration.newsAPIKey)
        ]

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NewsError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw NewsError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let newsResponse = try JSONDecoder().decode(NewsAPIResponse.self, from: data)

        return newsResponse.articles.map { article in
            NewsArticle(
                title: article.title,
                summary: article.description ?? article.content ?? "No description available",
                source: article.source.name,
                publishedDate: parseDate(article.publishedAt),
                category: category.displayName
            )
        }
    }

    // MARK: - Search News
    func searchNews(query: String, maxResults: Int = 10) async throws -> [NewsArticle] {
        var components = URLComponents(string: "\(APIConfiguration.newsAPIBaseURL)/everything")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "pageSize", value: "\(maxResults)"),
            URLQueryItem(name: "sortBy", value: "publishedAt"),
            URLQueryItem(name: "apiKey", value: APIConfiguration.newsAPIKey)
        ]

        guard let url = components.url else {
            throw NewsError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NewsError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw NewsError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let newsResponse = try JSONDecoder().decode(NewsAPIResponse.self, from: data)

        return newsResponse.articles.map { article in
            NewsArticle(
                title: article.title,
                summary: article.description ?? article.content ?? "No description available",
                source: article.source.name,
                publishedDate: parseDate(article.publishedAt),
                category: "Search Results"
            )
        }
    }

    // MARK: - Parse Date
    private func parseDate(_ dateString: String) -> Date {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: dateString) ?? Date()
    }
}

// MARK: - News Category
enum NewsCategory: String, CaseIterable {
    case business = "business"
    case entertainment = "entertainment"
    case general = "general"
    case health = "health"
    case science = "science"
    case sports = "sports"
    case technology = "technology"

    var displayName: String {
        switch self {
        case .business: return "Business"
        case .entertainment: return "Entertainment"
        case .general: return "General"
        case .health: return "Health"
        case .science: return "Science"
        case .sports: return "Sports"
        case .technology: return "Technology"
        }
    }
}

// MARK: - NewsAPI Response Models
private struct NewsAPIResponse: Codable {
    let status: String
    let totalResults: Int
    let articles: [NewsAPIArticle]
}

private struct NewsAPIArticle: Codable {
    let source: NewsAPISource
    let author: String?
    let title: String
    let description: String?
    let url: String
    let urlToImage: String?
    let publishedAt: String
    let content: String?
}

private struct NewsAPISource: Codable {
    let id: String?
    let name: String
}

// MARK: - News Error
enum NewsError: LocalizedError {
    case invalidURL
    case invalidResponse
    case requestFailed(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid news API URL"
        case .invalidResponse:
            return "Invalid response from news API"
        case .requestFailed(let statusCode):
            return "News request failed with status code: \(statusCode)"
        }
    }
}
