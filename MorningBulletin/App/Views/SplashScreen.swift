import SwiftUI

struct SplashScreen: View {
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.95
    @Binding var isShowing: Bool

    var body: some View {
        ZStack {
            Color(red: 0.98, green: 0.97, blue: 0.95)
                .ignoresSafeArea()

            // BULLETIN Logo - subtle and centered
            Image("BULLETIN")
                .resizable()
                .scaledToFit()
                .frame(width: 180)
                .scaleEffect(scale)
                .opacity(opacity)
        }
        .onAppear {
            // Subtle reveal animation
            withAnimation(.easeOut(duration: 1.0)) {
                opacity = 1
                scale = 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.6)) {
                    opacity = 0
                    scale = 1.05
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    isShowing = false
                }
            }
        }
    }
}
