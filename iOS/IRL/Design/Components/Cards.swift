import SwiftUI

// MARK: - Nearby User Card

struct NearbyUserCard: View {
    let user: NearbyUser
    let onTap: () -> Void

    @State private var isPressed = false
    @State private var hasAppeared = false

    var body: some View {
        Button(action: {
            Theme.Haptics.medium()
            onTap()
        }) {
            HStack(spacing: Theme.Spacing.md) {
                // Avatar
                AvatarView(
                    url: user.user.photoURL,
                    size: 64,
                    isPremium: user.user.isPremium
                )

                // Info
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    HStack(spacing: Theme.Spacing.xs) {
                        Text(user.user.name)
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Text("\(user.user.age)")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }

                    // Proximity indicator
                    ProximityIndicator(proximity: user.proximity)
                }

                Spacer()

                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(Theme.Colors.textTertiary.opacity(0.1), lineWidth: 1)
            }
            .scaleEffect(isPressed ? 0.98 : 1)
            .opacity(hasAppeared ? user.proximity.opacity : 0)
            .offset(y: hasAppeared ? 0 : 20)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
        .onAppear {
            withAnimation(Theme.Animations.enter.delay(Double.random(in: 0...0.2))) {
                hasAppeared = true
            }
        }
    }
}

// MARK: - Avatar View

struct AvatarView: View {
    let url: URL?
    let size: CGFloat
    let isPremium: Bool

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .empty:
                Circle()
                    .fill(Theme.Colors.surfaceElevated)
                    .overlay {
                        Image(systemName: "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }

            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)

            case .failure:
                Circle()
                    .fill(Theme.Colors.surfaceElevated)
                    .overlay {
                        Image(systemName: "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }

            @unknown default:
                EmptyView()
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            if isPremium {
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.premium, Theme.Colors.premium.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
            }
        }
    }
}

// MARK: - Proximity Indicator

struct ProximityIndicator: View {
    let proximity: NearbyUser.Proximity

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            // Dots
            HStack(spacing: 3) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(index <= (2 - proximity.rawValue)
                              ? Theme.Colors.accent
                              : Theme.Colors.textTertiary.opacity(0.3))
                        .frame(width: 6, height: 6)
                }
            }

            Text(proximity.label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }
}

// MARK: - Signal Card (Received)

struct SignalCard: View {
    let signal: Signal
    let sender: User
    let onAccept: () -> Void
    let onIgnore: () -> Void

    @State private var hasAppeared = false
    @State private var pulseScale: CGFloat = 1

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            // Avatar with pulse
            ZStack {
                // Pulse rings
                ForEach(0..<3) { index in
                    Circle()
                        .stroke(Theme.Colors.accent.opacity(0.2), lineWidth: 1)
                        .frame(width: 120 + CGFloat(index * 30), height: 120 + CGFloat(index * 30))
                        .scaleEffect(pulseScale)
                        .opacity(2 - pulseScale)
                }

                AvatarView(url: sender.photoURL, size: 100, isPremium: sender.isPremium)
            }
            .onAppear {
                withAnimation(Theme.Animations.pulse) {
                    pulseScale = 1.3
                }
            }

            // Info
            VStack(spacing: Theme.Spacing.xs) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(sender.name)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(sender.age)")
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                if let bio = sender.bio {
                    Text(bio)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }

            // Audio meme indicator
            if signal.audioMemeId != nil {
                AudioMemePreview(memeId: signal.audioMemeId!)
            }

            // Actions
            HStack(spacing: Theme.Spacing.md) {
                SecondaryButton("Ignore", icon: "xmark", action: onIgnore)
                PrimaryButton("Accept", icon: "checkmark", action: onAccept)
            }
        }
        .padding(Theme.Spacing.xl)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .opacity(hasAppeared ? 1 : 0)
        .scaleEffect(hasAppeared ? 1 : 0.9)
        .onAppear {
            withAnimation(Theme.Animations.enter) {
                hasAppeared = true
            }
        }
    }
}

// MARK: - Audio Meme Preview

struct AudioMemePreview: View {
    let memeId: String

    @State private var isPlaying = false
    @State private var audioMeme: AudioMeme?

    var body: some View {
        Button(action: {
            Theme.Haptics.soft()
            isPlaying.toggle()
        }) {
            HStack(spacing: Theme.Spacing.sm) {
                // Play button
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(Theme.Colors.surfaceElevated)
                    .clipShape(Circle())

                // Waveform
                WaveformView(isPlaying: isPlaying)
                    .frame(height: 24)

                // Label
                Text(audioMeme?.name ?? "Voice")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.Colors.surfaceElevated.opacity(0.5))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Waveform View

struct WaveformView: View {
    let isPlaying: Bool

    @State private var heights: [CGFloat] = (0..<20).map { _ in CGFloat.random(in: 0.3...1) }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<20, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(Theme.Colors.textSecondary)
                    .frame(width: 2)
                    .scaleEffect(y: isPlaying ? heights[index] : 0.3, anchor: .center)
                    .animation(
                        isPlaying
                            ? .easeInOut(duration: 0.2).repeatForever().delay(Double(index) * 0.02)
                            : .easeOut(duration: 0.2),
                        value: isPlaying
                    )
            }
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: Message
    let isFromMe: Bool

    var body: some View {
        HStack {
            if isFromMe { Spacer(minLength: 60) }

            switch message.content {
            case .text(let text):
                Text(text)
                    .font(Theme.Typography.body)
                    .foregroundStyle(isFromMe ? Theme.Colors.background : Theme.Colors.textPrimary)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(isFromMe ? Theme.Colors.accent : Theme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))

            case .audioMeme(let memeId):
                AudioMemePreview(memeId: memeId)
            }

            if !isFromMe { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Preview

#Preview("Cards") {
    ScrollView {
        VStack(spacing: 20) {
            NearbyUserCard(
                user: NearbyUser(
                    user: User(id: "1", name: "Sarah", age: 24, isPremium: true),
                    proximity: .veryClose,
                    appearedAt: Date()
                )
            ) {}

            NearbyUserCard(
                user: NearbyUser(
                    user: User(id: "2", name: "Alex", age: 27),
                    proximity: .close,
                    appearedAt: Date()
                )
            ) {}

            NearbyUserCard(
                user: NearbyUser(
                    user: User(id: "3", name: "Jordan", age: 22),
                    proximity: .nearby,
                    appearedAt: Date()
                )
            ) {}
        }
        .padding()
    }
    .background(Theme.Colors.background)
}
