import SwiftUI
import AuthenticationServices

// MARK: - Onboarding View

struct OnboardingView: View {
    @Environment(AppState.self) private var appState

    @State private var currentPage = 0
    @State private var isSigningIn = false

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "location.fill",
            title: "Real presence",
            subtitle: "See who's actually here.\nRight now. Within 25 meters."
        ),
        OnboardingPage(
            icon: "eye.slash.fill",
            title: "No history",
            subtitle: "Gone is gone.\nNo lurking. No stalking."
        ),
        OnboardingPage(
            icon: "bolt.fill",
            title: "One chance",
            subtitle: "Send a signal. They respond or they don't.\nNo games."
        )
    ]

    var body: some View {
        ZStack {
            Theme.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Pages
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                Spacer()

                // Bottom section
                VStack(spacing: Theme.Spacing.lg) {
                    // Page indicators
                    HStack(spacing: Theme.Spacing.xs) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(index == currentPage
                                      ? Theme.Colors.accent
                                      : Theme.Colors.textTertiary.opacity(0.3))
                                .frame(width: index == currentPage ? 24 : 8, height: 8)
                                .animation(Theme.Animations.quick, value: currentPage)
                        }
                    }

                    // Sign in button
                    SignInWithAppleButton(.continue) { request in
                        request.requestedScopes = [.email, .fullName]
                    } onCompletion: { result in
                        handleSignInResult(result)
                    }
                    .signInWithAppleButtonStyle(.white)
                    .frame(height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                    .disabled(isSigningIn)
                    .opacity(isSigningIn ? 0.6 : 1)

                    // Terms
                    Text("By continuing, you agree to our Terms & Privacy Policy")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.xxl)
            }
        }
    }

    private func handleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let appleIDCredential = auth.credential as? ASAuthorizationAppleIDCredential,
                  let identityToken = appleIDCredential.identityToken,
                  let tokenString = String(data: identityToken, encoding: .utf8) else {
                return
            }

            isSigningIn = true
            Theme.Haptics.medium()

            Task {
                do {
                    let nonce = UUID().uuidString // In production, use proper nonce generation
                    let user = try await SupabaseService.shared.signInWithApple(
                        idToken: tokenString,
                        nonce: nonce
                    )

                    await MainActor.run {
                        appState.currentUser = user
                        appState.isPremium = user.isPremium

                        Theme.Haptics.success()
                        withAnimation(Theme.Animations.smooth) {
                            appState.authState = .authenticated
                        }
                    }
                } catch {
                    await MainActor.run {
                        isSigningIn = false
                        Theme.Haptics.error()
                    }
                }
            }

        case .failure:
            Theme.Haptics.error()
        }
    }
}

// MARK: - Onboarding Page Model

struct OnboardingPage {
    let icon: String
    let title: String
    let subtitle: String
}

// MARK: - Onboarding Page View

struct OnboardingPageView: View {
    let page: OnboardingPage

    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()

            // Icon
            ZStack {
                // Glow
                Circle()
                    .fill(Theme.Colors.accent.opacity(0.1))
                    .frame(width: 140, height: 140)
                    .blur(radius: 30)

                // Icon background
                Circle()
                    .fill(Theme.Colors.surface)
                    .frame(width: 100, height: 100)

                Image(systemName: page.icon)
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.Colors.accent)
            }
            .scaleEffect(hasAppeared ? 1 : 0.8)
            .opacity(hasAppeared ? 1 : 0)

            // Text
            VStack(spacing: Theme.Spacing.sm) {
                Text(page.title)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(page.subtitle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .offset(y: hasAppeared ? 0 : 20)
            .opacity(hasAppeared ? 1 : 0)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .onAppear {
            withAnimation(Theme.Animations.enter.delay(0.1)) {
                hasAppeared = true
            }
        }
        .onDisappear {
            hasAppeared = false
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingView()
        .environment(AppState())
}
