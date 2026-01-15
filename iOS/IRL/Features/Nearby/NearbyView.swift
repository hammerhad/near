import SwiftUI

// MARK: - Nearby View

struct NearbyView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    @State private var presenceService = PresenceService.shared
    @State private var locationService = LocationService.shared
    @State private var isInitializing = true
    @State private var showLocationPrompt = false
    @State private var nearbyCount: Int = 0

    var body: some View {
        ZStack {
            Theme.Colors.background
                .ignoresSafeArea()

            // Content based on state
            if !locationService.isAuthorized {
                LocationPermissionView(onRequest: requestLocation)
            } else if isInitializing {
                InitializingView()
            } else if presenceService.nearbyUsers.isEmpty {
                EmptyNearbyView()
            } else {
                NearbyListView(
                    users: presenceService.nearbyUsers,
                    onUserTap: handleUserTap
                )
            }

            // Header overlay
            VStack {
                NearbyHeader(
                    count: presenceService.nearbyUsers.count,
                    isScanning: presenceService.isScanning
                )
                Spacer()
            }
        }
        .onAppear {
            startScanning()
        }
        .onDisappear {
            // Don't stop scanning when switching tabs
        }
        .onChange(of: presenceService.nearbyUsers.count) { old, new in
            if new != old {
                animateCountChange(from: old, to: new)
            }
        }
    }

    private func startScanning() {
        guard locationService.isAuthorized else {
            isInitializing = false
            return
        }

        presenceService.startScanning()

        // Wait for initial scan
        Task {
            try? await Task.sleep(for: .seconds(2))
            await MainActor.run {
                withAnimation(Theme.Animations.smooth) {
                    isInitializing = false
                }
            }
        }
    }

    private func requestLocation() {
        locationService.requestAuthorization()

        // Watch for authorization changes
        locationService.onAuthorizationChange = { status in
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                withAnimation(Theme.Animations.smooth) {
                    isInitializing = true
                }
                startScanning()
            }
        }
    }

    private func handleUserTap(_ user: NearbyUser) {
        Theme.Haptics.medium()
        router.presentedSheet = .signalOptions(user.user)
    }

    private func animateCountChange(from old: Int, to new: Int) {
        if new > old {
            // New person appeared
            Theme.Haptics.soft()
        }
        withAnimation(Theme.Animations.quick) {
            nearbyCount = new
        }
    }
}

// MARK: - Nearby Header

struct NearbyHeader: View {
    let count: Int
    let isScanning: Bool

    @State private var animatedCount: Int = 0
    @State private var pulseOpacity: Double = 0

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                HStack(spacing: Theme.Spacing.sm) {
                    Text("Nearby")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    // Live indicator
                    if isScanning {
                        HStack(spacing: Theme.Spacing.xxs) {
                            Circle()
                                .fill(Theme.Colors.success)
                                .frame(width: 6, height: 6)
                                .overlay {
                                    Circle()
                                        .fill(Theme.Colors.success)
                                        .opacity(pulseOpacity)
                                        .scaleEffect(1.5)
                                }

                            Text("Live")
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                        .onAppear {
                            withAnimation(Theme.Animations.pulse) {
                                pulseOpacity = 0.5
                            }
                        }
                    }
                }

                // Count
                Text(countText)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .contentTransition(.numericText())
            }

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.top, Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.sm)
        .background {
            // Gradient fade
            LinearGradient(
                colors: [Theme.Colors.background, Theme.Colors.background.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .onChange(of: count) { _, new in
            withAnimation(Theme.Animations.quick) {
                animatedCount = new
            }
        }
        .onAppear {
            animatedCount = count
        }
    }

    private var countText: String {
        switch animatedCount {
        case 0: return "No one around"
        case 1: return "1 person nearby"
        default: return "\(animatedCount) people nearby"
        }
    }
}

// MARK: - Nearby List View

struct NearbyListView: View {
    let users: [NearbyUser]
    let onUserTap: (NearbyUser) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.sm) {
                // Spacer for header
                Color.clear.frame(height: 100)

                ForEach(users) { user in
                    NearbyUserCard(user: user) {
                        onUserTap(user)
                    }
                    .transition(.cardAppear)
                }

                // Bottom padding for tab bar
                Color.clear.frame(height: 100)
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - Empty Nearby View

struct EmptyNearbyView: View {
    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()

            // Illustration
            ZStack {
                // Soft glow
                Circle()
                    .fill(Theme.Colors.accent.opacity(0.05))
                    .frame(width: 200, height: 200)
                    .blur(radius: 40)

                // Icon
                Circle()
                    .fill(Theme.Colors.surface)
                    .frame(width: 100, height: 100)
                    .overlay {
                        Image(systemName: "location.slash")
                            .font(.system(size: 40, weight: .light))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
            }
            .scaleEffect(hasAppeared ? 1 : 0.9)
            .opacity(hasAppeared ? 1 : 0)

            // Text
            VStack(spacing: Theme.Spacing.sm) {
                Text("No one close right now")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("People will appear when they're\nwithin 25 meters of you")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .multilineTextAlignment(.center)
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
    }
}

// MARK: - Location Permission View

struct LocationPermissionView: View {
    let onRequest: () -> Void

    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(Theme.Colors.accent.opacity(0.1))
                    .frame(width: 120, height: 120)
                    .blur(radius: 20)

                Circle()
                    .fill(Theme.Colors.surface)
                    .frame(width: 100, height: 100)
                    .overlay {
                        Image(systemName: "location.fill")
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(Theme.Colors.accent)
                    }
            }
            .scaleEffect(hasAppeared ? 1 : 0.8)
            .opacity(hasAppeared ? 1 : 0)

            // Text
            VStack(spacing: Theme.Spacing.sm) {
                Text("Enable location")
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("IRL needs your location to show you\nwho's nearby. We never track you\nwhen the app is closed.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .offset(y: hasAppeared ? 0 : 20)
            .opacity(hasAppeared ? 1 : 0)

            Spacer()

            // Button
            PrimaryButton("Enable Location", icon: "location.fill") {
                onRequest()
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .offset(y: hasAppeared ? 0 : 30)
            .opacity(hasAppeared ? 1 : 0)

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .onAppear {
            withAnimation(Theme.Animations.enter.delay(0.1)) {
                hasAppeared = true
            }
        }
    }
}

// MARK: - Initializing View

struct InitializingView: View {
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            // Custom loader
            ZStack {
                // Outer ring
                Circle()
                    .stroke(Theme.Colors.textTertiary.opacity(0.2), lineWidth: 2)
                    .frame(width: 60, height: 60)

                // Animated arc
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(Theme.Colors.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(rotation))

                // Center dot
                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 8, height: 8)
                    .scaleEffect(scale)
            }

            Text("Scanning nearby...")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .onAppear {
            withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(Theme.Animations.pulse) {
                scale = 1.2
            }
        }
    }
}

// MARK: - Preview

#Preview("With Users") {
    NearbyView()
        .environment(AppState())
        .environment(Router())
}

#Preview("Empty") {
    EmptyNearbyView()
        .background(Theme.Colors.background)
}

#Preview("Location Permission") {
    LocationPermissionView {}
        .background(Theme.Colors.background)
}
