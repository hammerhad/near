import SwiftUI

// MARK: - Splash View

struct SplashView: View {
    @Environment(AppState.self) private var appState

    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0

    var body: some View {
        ZStack {
            // Background
            Theme.Colors.background
                .ignoresSafeArea()

            // Animated rings
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(
                        Theme.Colors.accent.opacity(0.1),
                        lineWidth: 1
                    )
                    .frame(width: 200 + CGFloat(index * 60), height: 200 + CGFloat(index * 60))
                    .scaleEffect(ringScale)
                    .opacity(ringOpacity)
            }

            // Logo
            VStack(spacing: Theme.Spacing.md) {
                // App icon / logo
                ZStack {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 80, height: 80)

                    Image(systemName: "location.fill")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(Theme.Colors.background)
                }

                Text("IRL")
                    .font(.system(size: 32, weight: .bold, design: .default))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .tracking(4)
            }
            .scaleEffect(logoScale)
            .opacity(logoOpacity)
        }
        .onAppear {
            performAnimation()
        }
    }

    private func performAnimation() {
        // Haptic on appear
        Theme.Haptics.soft()

        // Logo entrance
        withAnimation(.spring(duration: 0.8, bounce: 0.3)) {
            logoScale = 1
            logoOpacity = 1
        }

        // Rings expand
        withAnimation(.spring(duration: 1.2, bounce: 0.2).delay(0.2)) {
            ringScale = 1
            ringOpacity = 1
        }

        // Check auth after animation
        Task {
            try? await Task.sleep(for: .seconds(1.5))

            // Try to restore session
            do {
                if let user = try await SupabaseService.shared.restoreSession() {
                    await MainActor.run {
                        appState.currentUser = user
                        appState.isPremium = user.isPremium

                        Theme.Haptics.success()
                        withAnimation(Theme.Animations.smooth) {
                            appState.authState = .authenticated
                        }
                    }
                } else {
                    await MainActor.run {
                        withAnimation(Theme.Animations.smooth) {
                            appState.authState = .unauthenticated
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    withAnimation(Theme.Animations.smooth) {
                        appState.authState = .unauthenticated
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    SplashView()
        .environment(AppState())
}
