import SwiftUI

struct SplashScreen: View {
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.8
    @Binding var isShowing: Bool

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                // Icon/Logo
                ZStack {
                    Circle()
                        .fill(Color(red: 0.15, green: 0.15, blue: 0.15))
                        .frame(width: 120, height: 120)

                    Image(systemName: "newspaper.fill")
                        .font(.system(size: 50))
                        .foregroundColor(Color(red: 0.98, green: 0.97, blue: 0.95))
                }
                .scaleEffect(scale)
                .opacity(opacity)

                // App Name
                VStack(spacing: 8) {
                    Text("MORNING BULLETIN")
                        .font(.system(size: 24, weight: .medium, design: .serif))
                        .tracking(4)
                        .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))

                    Text("Your Daily Brief")
                        .font(.system(size: 14, weight: .regular, design: .serif))
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 0.5))
                }
                .opacity(opacity)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                opacity = 1
                scale = 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.5)) {
                    opacity = 0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    isShowing = false
                }
            }
        }
    }
}
