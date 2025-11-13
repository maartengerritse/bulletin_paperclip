import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) var dismiss
    @State private var currentPage = 0
    let totalPages = 4

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Close button
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))
                    }
                    .padding()
                }

                TabView(selection: $currentPage) {
                    // Page 1: Welcome
                    OnboardingPage(
                        icon: "newspaper.fill",
                        title: "Welcome to\nMorning Bulletin",
                        description: "Start your day with a personalized audio briefing of your calendar, emails, news, and weather.",
                        iconColor: Color(red: 0.2, green: 0.2, blue: 0.2)
                    )
                    .tag(0)

                    // Page 2: Two Hosts
                    OnboardingPage(
                        icon: "person.2.fill",
                        title: "Two AI Hosts",
                        description: "Listen to your bulletin delivered by two conversational AI hosts in a BBC-style format. Choose from different voices and accents.",
                        iconColor: Color.blue
                    )
                    .tag(1)

                    // Page 3: Connect Sources
                    OnboardingPage(
                        icon: "link.circle.fill",
                        title: "Connect Your Sources",
                        description: "Link your Google Calendar, Gmail, and preferred news sources to create your personalized morning brief.",
                        iconColor: Color.green
                    )
                    .tag(2)

                    // Page 4: Customize
                    OnboardingPage(
                        icon: "slider.horizontal.3",
                        title: "Customize Your Bulletin",
                        description: "Drag and drop to reorder sections. Enable or disable what matters to you. Your bulletin, your way.",
                        iconColor: Color.orange
                    )
                    .tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Custom page indicator
                HStack(spacing: 8) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        Circle()
                            .fill(currentPage == index ? Color(red: 0.2, green: 0.2, blue: 0.2) : Color.gray.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .animation(.spring(), value: currentPage)
                    }
                }
                .padding(.bottom, 20)

                // Navigation buttons
                HStack(spacing: 16) {
                    if currentPage > 0 {
                        Button(action: { withAnimation { currentPage -= 1 }}) {
                            Text("Back")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(Color(red: 0.3, green: 0.3, blue: 0.3))
                                .padding(.horizontal, 32)
                                .padding(.vertical, 14)
                                .background(Color.white)
                                .cornerRadius(12)
                        }
                    }

                    Spacer()

                    Button(action: {
                        if currentPage < totalPages - 1 {
                            withAnimation { currentPage += 1 }
                        } else {
                            dismiss()
                        }
                    }) {
                        Text(currentPage == totalPages - 1 ? "Get Started" : "Next")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 14)
                            .background(Color(red: 0.2, green: 0.2, blue: 0.2))
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
            }
        }
    }
}

struct OnboardingPage: View {
    let icon: String
    let title: String
    let description: String
    let iconColor: Color

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 140, height: 140)

                Image(systemName: icon)
                    .font(.system(size: 60))
                    .foregroundColor(iconColor)
            }

            // Content
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)

                Text(description)
                    .font(.system(size: 17, weight: .regular, design: .serif))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 32)
            }

            Spacer()
        }
    }
}
