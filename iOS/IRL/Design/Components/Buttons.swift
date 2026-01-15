import SwiftUI

// MARK: - Primary Button

struct PrimaryButton: View {
    let title: String
    let icon: String?
    let isLoading: Bool
    let action: () -> Void

    init(
        _ title: String,
        icon: String? = nil,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.action = action
    }

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            Theme.Haptics.medium()
            action()
        }) {
            HStack(spacing: Theme.Spacing.xs) {
                if isLoading {
                    LoadingDots()
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .semibold))
                    }
                    Text(title)
                        .font(Theme.Typography.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(Theme.Colors.background)
            .background(Theme.Colors.accent)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .scaleEffect(isPressed ? 0.97 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
        .disabled(isLoading)
    }
}

// MARK: - Secondary Button

struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(
        _ title: String,
        icon: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            Theme.Haptics.light()
            action()
        }) {
            HStack(spacing: Theme.Spacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                }
                Text(title)
                    .font(Theme.Typography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(Theme.Colors.textPrimary)
            .background(Theme.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(Theme.Colors.textTertiary.opacity(0.3), lineWidth: 1)
            }
            .scaleEffect(isPressed ? 0.97 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Ghost Button

struct GhostButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(
        _ title: String,
        icon: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: {
            Theme.Haptics.soft()
            action()
        }) {
            HStack(spacing: Theme.Spacing.xxs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .medium))
                }
                Text(title)
                    .font(Theme.Typography.subheadline)
            }
            .foregroundStyle(Theme.Colors.textSecondary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Icon Button

struct IconButton: View {
    let icon: String
    let size: Size
    let action: () -> Void

    enum Size {
        case small, medium, large

        var dimension: CGFloat {
            switch self {
            case .small: return 36
            case .medium: return 44
            case .large: return 56
            }
        }

        var iconSize: CGFloat {
            switch self {
            case .small: return 16
            case .medium: return 20
            case .large: return 24
            }
        }
    }

    init(
        icon: String,
        size: Size = .medium,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.size = size
        self.action = action
    }

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            Theme.Haptics.light()
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: size.iconSize, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .frame(width: size.dimension, height: size.dimension)
                .background(Theme.Colors.surfaceElevated)
                .clipShape(Circle())
                .scaleEffect(isPressed ? 0.92 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Premium Button

struct PremiumButton: View {
    let title: String
    let subtitle: String?
    let action: () -> Void

    init(
        _ title: String,
        subtitle: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.action = action
    }

    @State private var isPressed = false
    @State private var shimmerOffset: CGFloat = -200

    var body: some View {
        Button(action: {
            Theme.Haptics.medium()
            action()
        }) {
            VStack(spacing: Theme.Spacing.xxs) {
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14, weight: .semibold))
                    Text(title)
                        .font(Theme.Typography.headline)
                }

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.premium.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: subtitle != nil ? 64 : 52)
            .foregroundStyle(.white)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.Colors.premium,
                                Theme.Colors.premium.opacity(0.8)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                // Shimmer effect
                Rectangle()
                    .fill(Theme.Colors.shimmer)
                    .offset(x: shimmerOffset)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .scaleEffect(isPressed ? 0.97 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
        .onAppear {
            withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                shimmerOffset = 400
            }
        }
    }
}

// MARK: - Pressable Button Style

struct PressableButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                withAnimation(Theme.Animations.quick) {
                    isPressed = newValue
                }
            }
    }
}

// MARK: - Loading Dots

struct LoadingDots: View {
    @State private var activeIndex = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Theme.Colors.background)
                    .frame(width: 6, height: 6)
                    .opacity(index == activeIndex ? 1 : 0.3)
                    .scaleEffect(index == activeIndex ? 1.2 : 1)
            }
        }
        .onAppear {
            Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { _ in
                withAnimation(Theme.Animations.quick) {
                    activeIndex = (activeIndex + 1) % 3
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        PrimaryButton("Continue", icon: "arrow.right") {}
        PrimaryButton("Loading", isLoading: true) {}
        SecondaryButton("Skip", icon: "xmark") {}
        GhostButton("Learn more", icon: "info.circle") {}
        HStack {
            IconButton(icon: "xmark", size: .small) {}
            IconButton(icon: "heart.fill", size: .medium) {}
            IconButton(icon: "message.fill", size: .large) {}
        }
        PremiumButton("Unlock Priority", subtitle: "Stand out for 30 min") {}
    }
    .padding()
    .background(Theme.Colors.background)
}
