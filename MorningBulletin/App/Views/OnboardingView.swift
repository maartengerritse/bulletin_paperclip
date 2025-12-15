//
//  OnboardingView.swift
//  MorningBulletin
//
//  Created on 2025-12-15.
//

import SwiftUI

struct OnboardingView: View {
    private let backendAPIService = BackendAPIService()
    @Binding var hasCompletedOnboarding: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var userIdInput: String = ""
    @State private var isValidating: Bool = false
    @State private var errorMessage: String?
    @State private var showError: Bool = false

    var body: some View {
        ZStack {
            // Light grey background matching app design
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Spacer()

                // Welcome Section with BULLETIN logo
                VStack(spacing: 20) {
                    // BULLETIN Logo
                    Image("BULLETIN")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 80)

                    Text("Welcome to Morning Bulletin")
                        .font(.system(size: 28, weight: .semibold, design: .serif))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)

                    Text("Your daily briefing, personalized")
                        .font(.system(size: 16, weight: .regular, design: .serif))
                        .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                        .padding(.top, 4)
                }

                Spacer()

                // User ID Input Section
                VStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Enter Your User ID")
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))

                        Text("Get your User ID from the admin panel or contact support")
                            .font(.system(size: 14, weight: .regular, design: .serif))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))

                        HStack {
                            Image(systemName: "person.circle.fill")
                                .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.4))
                                .font(.system(size: 20))

                            TextField("User ID", text: $userIdInput)
                                .textFieldStyle(PlainTextFieldStyle())
                                .font(.system(size: 16, weight: .regular, design: .serif))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                .autocapitalization(.none)
                                .autocorrectionDisabled(true)
                                .disabled(isValidating)
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(red: 0.9, green: 0.9, blue: 0.9), lineWidth: 1)
                        )
                    }
                    .padding(.horizontal, 32)

                    // Get Started Button with orange accent
                    Button(action: validateAndContinue) {
                        HStack {
                            if isValidating {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                                Text("Validating...")
                                    .font(.system(size: 17, weight: .semibold, design: .serif))
                            } else {
                                Text("Get Started")
                                    .font(.system(size: 17, weight: .semibold, design: .serif))
                                Image(systemName: "arrow.right.circle.fill")
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Color.orange)
                        .cornerRadius(12)
                    }
                    .disabled(userIdInput.isEmpty || isValidating)
                    .opacity((userIdInput.isEmpty || isValidating) ? 0.6 : 1.0)
                    .padding(.horizontal, 32)
                }

                Spacer()

                // Skip Button
                Button(action: {
                    // Skip onboarding - user can set User ID later in settings
                    completeOnboarding(withUserId: nil)
                }) {
                    Text("Skip for now")
                        .font(.system(size: 15, weight: .regular, design: .serif))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                        .underline()
                }
                .padding(.bottom, 40)
            }
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {
                showError = false
            }
        } message: {
            Text(errorMessage ?? "An unknown error occurred")
        }
    }

    private func validateAndContinue() {
        guard !userIdInput.isEmpty else { return }

        isValidating = true
        errorMessage = nil

        // Validate User ID with backend
        Task {
            do {
                // Fetch user details to validate the ID
                let userData = try await backendAPIService.fetchUserDetails(userId: userIdInput)

                await MainActor.run {
                    // Valid user ID - save and complete onboarding
                    completeOnboarding(withUserId: userIdInput)
                }
            } catch {
                await MainActor.run {
                    isValidating = false
                    errorMessage = "Invalid User ID. Please check and try again."
                    showError = true
                }
            }
        }
    }

    private func completeOnboarding(withUserId userId: String?) {
        // Save User ID if provided
        if let userId = userId {
            UserDefaults.standard.set(userId, forKey: "backendUserId")
        }

        // Mark onboarding as complete
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")

        // Trigger transition to main app
        withAnimation(.spring()) {
            hasCompletedOnboarding = true
        }

        // Dismiss the view (works both for fullScreenCover and initial presentation)
        dismiss()
    }
}

#Preview {
    OnboardingView(hasCompletedOnboarding: .constant(false))
}
