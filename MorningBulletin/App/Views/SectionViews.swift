import SwiftUI

// MARK: - Weather Section
struct WeatherSectionView: View {
    let weather: WeatherInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Weather", icon: "cloud.sun")

            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Int(weather.temperature))°")
                        .font(.system(size: 56, weight: .light, design: .rounded))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                    Text(weather.condition)
                        .font(.system(size: 16, weight: .regular, design: .serif))
                        .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 11))
                        Text("\(Int(weather.high))°")
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                    HStack(spacing: 6) {
                        Image(systemName: "arrow.down")
                            .font(.system(size: 11))
                        Text("\(Int(weather.low))°")
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                    Text("\(weather.humidity)% humidity")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        .padding(.top, 4)
                }
            }

            Text(weather.location)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
        }
    }
}

// MARK: - Calendar Section
struct CalendarSectionView: View {
    let events: [CalendarEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Today's Schedule", icon: "calendar")

            VStack(alignment: .leading, spacing: 16) {
                ForEach(events) { event in
                    EventRow(event: event)
                }
            }
        }
    }
}

struct EventRow: View {
    let event: CalendarEvent

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(timeString)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text(durationString)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
            }
            .frame(width: 80, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                if let location = event.location {
                    HStack(spacing: 4) {
                        Image(systemName: "location")
                            .font(.system(size: 10))
                        Text(location)
                    }
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
            }

            Spacer()
        }
    }

    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: event.startTime)
    }

    private var durationString: String {
        let minutes = Int(event.endTime.timeIntervalSince(event.startTime) / 60)
        return "\(minutes) min"
    }
}

// MARK: - Email Section
struct EmailSectionView: View {
    let emails: [EmailSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Recent Messages", icon: "envelope")

            VStack(alignment: .leading, spacing: 20) {
                ForEach(emails.prefix(5)) { email in
                    EmailRow(email: email)
                }
            }
        }
    }
}

struct EmailRow: View {
    let email: EmailSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(email.from)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

                if email.isImportant {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.2))
                }

                Spacer()

                Text(timeAgo)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))
            }

            Text(email.subject)
                .font(.system(size: 16, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                .lineLimit(1)

            Text(email.snippet)
                .font(.system(size: 14, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                .lineLimit(2)
        }
    }

    private var timeAgo: String {
        let interval = Date().timeIntervalSince(email.receivedDate)
        let hours = Int(interval / 3600)
        if hours < 1 {
            return "Just now"
        } else if hours == 1 {
            return "1 hour ago"
        } else {
            return "\(hours) hours ago"
        }
    }
}

// MARK: - News Section
struct NewsSectionView: View {
    let articles: [NewsArticle]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Headlines", icon: "newspaper")

            VStack(alignment: .leading, spacing: 24) {
                ForEach(articles) { article in
                    NewsRow(article: article)
                }
            }
        }
    }
}

struct NewsRow: View {
    let article: NewsArticle

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(article.category.uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                Text("•")
                    .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))

                Text(article.source)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))

                Spacer()

                Text(timeAgo)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))
            }

            Text(article.title)
                .font(.system(size: 18, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                .lineLimit(2)

            Text(article.summary)
                .font(.system(size: 14, weight: .regular, design: .serif))
                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                .lineLimit(3)
        }
    }

    private var timeAgo: String {
        let interval = Date().timeIntervalSince(article.publishedDate)
        let hours = Int(interval / 3600)
        if hours < 1 {
            return "Just now"
        } else if hours == 1 {
            return "1h ago"
        } else {
            return "\(hours)h ago"
        }
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .tracking(1.5)
                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))

            Rectangle()
                .fill(Color(red: 0.8, green: 0.8, blue: 0.8))
                .frame(height: 1)
        }
    }
}
