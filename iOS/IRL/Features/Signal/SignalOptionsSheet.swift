import SwiftUI

// MARK: - Signal Options Sheet

struct SignalOptionsSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    let user: User

    @State private var selectedMeme: AudioMeme?
    @State private var delayMinutes: Int = 0
    @State private var isSending = false
    @State private var showMemePicker = false
    @State private var hasAppeared = false

    private let delayOptions = [0, 5, 15, 30] // minutes

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    // User preview
                    UserPreviewSection(user: user)
                        .springAppear(delay: 0)

                    Divider()
                        .background(Theme.Colors.textTertiary.opacity(0.2))

                    // Send options
                    VStack(spacing: Theme.Spacing.md) {
                        // Send now (free)
                        SendOptionButton(
                            title: "Send now",
                            subtitle: "They'll see it immediately",
                            icon: "paperplane.fill",
                            isPremium: false,
                            isSelected: delayMinutes == 0
                        ) {
                            delayMinutes = 0
                        }
                        .springAppear(delay: 0.1)

                        // Delayed options (premium)
                        if appState.isPremium {
                            ForEach(delayOptions.dropFirst(), id: \.self) { minutes in
                                SendOptionButton(
                                    title: "Send in \(minutes) min",
                                    subtitle: "They'll see it later",
                                    icon: "clock.fill",
                                    isPremium: true,
                                    isSelected: delayMinutes == minutes
                                ) {
                                    delayMinutes = minutes
                                }
                                .springAppear(delay: 0.15 + Double(minutes) * 0.01)
                            }
                        } else {
                            // Upgrade prompt
                            PremiumUpgradeCard {
                                router.dismissSheet()
                                router.presentedFullScreen = .premium
                            }
                            .springAppear(delay: 0.15)
                        }
                    }

                    Divider()
                        .background(Theme.Colors.textTertiary.opacity(0.2))

                    // Audio meme attachment
                    AudioMemeSection(
                        selectedMeme: $selectedMeme,
                        onPickerTap: { showMemePicker = true }
                    )
                    .springAppear(delay: 0.2)

                    // Warning
                    WarningText()
                        .springAppear(delay: 0.25)
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) {
                // Send button
                VStack(spacing: Theme.Spacing.sm) {
                    PrimaryButton(
                        "Send Signal",
                        icon: "paperplane.fill",
                        isLoading: isSending
                    ) {
                        sendSignal()
                    }

                    Text("No undo. They disappear after sending.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.vertical, Theme.Spacing.md)
                .background(Theme.Colors.surface)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        router.dismissSheet()
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                }
            }
        }
        .sheet(isPresented: $showMemePicker) {
            AudioMemePickerSheet(selectedMeme: $selectedMeme)
        }
    }

    private func sendSignal() {
        isSending = true
        Theme.Haptics.medium()

        Task {
            do {
                let delay = delayMinutes > 0 ? TimeInterval(delayMinutes * 60) : nil

                _ = try await SupabaseService.shared.sendSignal(
                    to: user.id,
                    audioMemeId: selectedMeme?.id,
                    delay: delay
                )

                // Mark user as signaled (they disappear)
                PresenceService.shared.markUserAsSignaled(user.id)

                await MainActor.run {
                    Theme.Haptics.success()
                    router.dismissSheet()
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    Theme.Haptics.error()
                }
            }
        }
    }
}

// MARK: - User Preview Section

struct UserPreviewSection: View {
    let user: User

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            AvatarView(url: user.photoURL, size: 72, isPremium: user.isPremium)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(user.name)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(user.age)")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                if let bio = user.bio {
                    Text(bio)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
    }
}

// MARK: - Send Option Button

struct SendOptionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let isPremium: Bool
    let isSelected: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            Theme.Haptics.selection()
            action()
        }) {
            HStack(spacing: Theme.Spacing.md) {
                // Icon
                ZStack {
                    Circle()
                        .fill(isSelected
                              ? Theme.Colors.accent
                              : Theme.Colors.surfaceElevated)
                        .frame(width: 44, height: 44)

                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(isSelected
                                         ? Theme.Colors.background
                                         : Theme.Colors.textSecondary)
                }

                // Text
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.Spacing.xs) {
                        Text(title)
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.textPrimary)

                        if isPremium {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.Colors.premium)
                        }
                    }

                    Text(subtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                Spacer()

                // Checkmark
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.Colors.accent)
                }
            }
            .padding(Theme.Spacing.md)
            .background(isSelected
                        ? Theme.Colors.accentSoft
                        : Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(isSelected
                            ? Theme.Colors.accent.opacity(0.3)
                            : Theme.Colors.textTertiary.opacity(0.1),
                            lineWidth: 1)
            }
            .scaleEffect(isPressed ? 0.98 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Premium Upgrade Card

struct PremiumUpgradeCard: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Theme.Colors.premiumGlow)
                        .frame(width: 44, height: 44)

                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.Colors.premium)
                }

                // Text
                VStack(alignment: .leading, spacing: 2) {
                    Text("Unlock delayed send")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("Send signals when timing is perfect")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.premium)
            }
            .padding(Theme.Spacing.md)
            .background(
                LinearGradient(
                    colors: [
                        Theme.Colors.premium.opacity(0.1),
                        Theme.Colors.premium.opacity(0.05)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(Theme.Colors.premium.opacity(0.3), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Audio Meme Section

struct AudioMemeSection: View {
    @Binding var selectedMeme: AudioMeme?
    let onPickerTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Add voice")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Button(action: onPickerTap) {
                HStack(spacing: Theme.Spacing.md) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(selectedMeme != nil
                                  ? Theme.Colors.accent
                                  : Theme.Colors.surfaceElevated)
                            .frame(width: 44, height: 44)

                        Image(systemName: selectedMeme != nil ? "waveform" : "plus")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(selectedMeme != nil
                                             ? Theme.Colors.background
                                             : Theme.Colors.textSecondary)
                    }

                    // Text
                    if let meme = selectedMeme {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(meme.name)
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.Colors.textPrimary)

                            Text(meme.category.displayName)
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                    } else {
                        Text("Choose a voice meme")
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }

                    Spacer()

                    if selectedMeme != nil {
                        Button {
                            Theme.Haptics.light()
                            selectedMeme = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .stroke(Theme.Colors.textTertiary.opacity(0.1), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Warning Text

struct WarningText: View {
    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "info.circle")
                .font(.system(size: 14))

            Text("Once sent, they'll disappear from your nearby list. No second chances.")
                .font(Theme.Typography.caption)
        }
        .foregroundStyle(Theme.Colors.textTertiary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Preview

#Preview {
    SignalOptionsSheet(user: User(id: "1", name: "Sarah", age: 24, bio: "Coffee enthusiast ☕️"))
        .environment(AppState())
        .environment(Router())
        .presentationDetents([.large])
        .presentationBackground(Theme.Colors.surface)
}
