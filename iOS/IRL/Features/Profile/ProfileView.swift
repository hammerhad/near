import SwiftUI

// MARK: - Profile View

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                // Header
                ProfileHeader()

                // Profile card
                if let user = appState.currentUser {
                    ProfileCard(user: user)
                }

                // Premium section
                if !appState.isPremium {
                    PremiumBanner {
                        router.presentedFullScreen = .premium
                    }
                } else {
                    PremiumStatusCard()
                }

                // Settings section
                SettingsSection()

                // Logout
                LogoutButton()

                // Bottom padding for tab bar
                Color.clear.frame(height: 100)
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
        .scrollIndicators(.hidden)
        .background(Theme.Colors.background)
    }
}

// MARK: - Profile Header

struct ProfileHeader: View {
    var body: some View {
        HStack {
            Text("Profile")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()
        }
        .padding(.top, Theme.Spacing.md)
    }
}

// MARK: - Profile Card

struct ProfileCard: View {
    let user: User
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            // Avatar
            ZStack {
                // Glow for premium
                if user.isPremium {
                    Circle()
                        .fill(Theme.Colors.premiumGlow)
                        .frame(width: 120, height: 120)
                        .blur(radius: 20)
                }

                AvatarView(url: user.photoURL, size: 100, isPremium: user.isPremium)
            }

            // Info
            VStack(spacing: Theme.Spacing.xs) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(user.name)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(user.age)")
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.textSecondary)

                    if user.isPremium {
                        Image(systemName: "sparkles")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.premium)
                    }
                }

                if let bio = user.bio {
                    Text(bio)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }

            // Edit button
            SecondaryButton("Edit Profile", icon: "pencil") {
                // Open edit sheet
                Theme.Haptics.light()
            }
        }
        .padding(Theme.Spacing.xl)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
    }
}

// MARK: - Premium Banner

struct PremiumBanner: View {
    let action: () -> Void

    @State private var shimmerOffset: CGFloat = -300

    var body: some View {
        Button(action: {
            Theme.Haptics.medium()
            action()
        }) {
            VStack(spacing: Theme.Spacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Unlock Premium")
                                .font(Theme.Typography.headline)
                        }
                        .foregroundStyle(.white)

                        Text("Delayed send · Priority visibility")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(.white.opacity(0.8))
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(Theme.Spacing.lg)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.Colors.premium,
                                Theme.Colors.premium.opacity(0.7)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                // Shimmer
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, .white.opacity(0.15), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .offset(x: shimmerOffset)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        }
        .buttonStyle(.plain)
        .onAppear {
            withAnimation(.linear(duration: 2.5).repeatForever(autoreverses: false)) {
                shimmerOffset = 500
            }
        }
    }
}

// MARK: - Premium Status Card

struct PremiumStatusCard: View {
    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.premiumGlow)
                    .frame(width: 48, height: 48)

                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.Colors.premium)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Premium Active")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("All features unlocked")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(Theme.Colors.premium)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }
}

// MARK: - Settings Section

struct SettingsSection: View {
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            SettingsRow(icon: "bell.fill", title: "Notifications") {
                // Open notifications settings
            }

            SettingsRow(icon: "lock.fill", title: "Privacy") {
                // Open privacy settings
            }

            SettingsRow(icon: "questionmark.circle.fill", title: "Help & Support") {
                // Open help
            }

            SettingsRow(icon: "doc.text.fill", title: "Terms & Privacy Policy") {
                // Open terms
            }
        }
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }
}

// MARK: - Settings Row

struct SettingsRow: View {
    let icon: String
    let title: String
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            Theme.Haptics.light()
            action()
        }) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .frame(width: 24)

                Text(title)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(Theme.Spacing.md)
            .background(isPressed ? Theme.Colors.surfaceElevated : .clear)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Logout Button

struct LogoutButton: View {
    @Environment(AppState.self) private var appState

    @State private var isLoggingOut = false

    var body: some View {
        Button(action: logout) {
            HStack {
                if isLoggingOut {
                    ProgressView()
                        .tint(Theme.Colors.error)
                } else {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .font(.system(size: 16))
                }
                Text("Sign Out")
                    .font(Theme.Typography.headline)
            }
            .foregroundStyle(Theme.Colors.error)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Theme.Colors.error.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .disabled(isLoggingOut)
    }

    private func logout() {
        isLoggingOut = true
        Theme.Haptics.medium()

        Task {
            do {
                try await SupabaseService.shared.signOut()
                await MainActor.run {
                    withAnimation(Theme.Animations.smooth) {
                        appState.authState = .unauthenticated
                        appState.currentUser = nil
                    }
                }
            } catch {
                await MainActor.run {
                    isLoggingOut = false
                    Theme.Haptics.error()
                }
            }
        }
    }
}

// MARK: - Profile Detail View

struct ProfileDetailView: View {
    @Environment(Router.self) private var router

    let user: User

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    // Large avatar
                    AvatarView(url: user.photoURL, size: 150, isPremium: user.isPremium)

                    // Info
                    VStack(spacing: Theme.Spacing.sm) {
                        HStack(spacing: Theme.Spacing.xs) {
                            Text(user.name)
                                .font(Theme.Typography.largeTitle)
                                .foregroundStyle(Theme.Colors.textPrimary)

                            Text("\(user.age)")
                                .font(Theme.Typography.title)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }

                        if let bio = user.bio {
                            Text(bio)
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.Colors.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                }
                .padding(.top, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        router.dismissFullScreen()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
            }
        }
    }
}

// MARK: - Settings Sheet

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    Text("Edit Profile")
                    Text("Notifications")
                }

                Section("Privacy") {
                    Text("Block List")
                    Text("Data & Privacy")
                }

                Section("About") {
                    Text("Help Center")
                    Text("Terms of Service")
                    Text("Privacy Policy")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ProfileView()
        .environment(AppState())
        .environment(Router())
}
