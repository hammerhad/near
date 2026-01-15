import SwiftUI

// MARK: - Messages View

struct MessagesView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    @State private var conversations: [Conversation] = []
    @State private var pendingSignals: [Signal] = []
    @State private var isLoading = true
    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            Theme.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                MessagesHeader()

                if isLoading {
                    Spacer()
                    ProgressView()
                        .tint(Theme.Colors.textSecondary)
                    Spacer()
                } else if conversations.isEmpty && pendingSignals.isEmpty {
                    EmptyMessagesView()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            // Pending signals section
                            if !pendingSignals.isEmpty {
                                PendingSignalsSection(
                                    signals: pendingSignals,
                                    onSignalTap: handleSignalTap
                                )
                            }

                            // Conversations section
                            if !conversations.isEmpty {
                                ConversationsSection(
                                    conversations: conversations,
                                    onConversationTap: handleConversationTap
                                )
                            }

                            // Bottom padding for tab bar
                            Color.clear.frame(height: 100)
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
        .task {
            await loadData()
        }
    }

    private func loadData() async {
        do {
            async let conversationsTask = SupabaseService.shared.getConversations()
            async let signalsTask = SupabaseService.shared.getPendingSignals()

            let (loadedConversations, loadedSignals) = try await (conversationsTask, signalsTask)

            await MainActor.run {
                conversations = loadedConversations
                pendingSignals = loadedSignals
                isLoading = false
            }
        } catch {
            await MainActor.run {
                isLoading = false
            }
        }
    }

    private func handleSignalTap(_ signal: Signal) {
        Theme.Haptics.medium()
        router.presentedSheet = .receivedSignal(signal)
    }

    private func handleConversationTap(_ conversation: Conversation) {
        Theme.Haptics.light()
        router.presentedFullScreen = .chat(conversation)
    }
}

// MARK: - Messages Header

struct MessagesHeader: View {
    var body: some View {
        HStack {
            Text("Messages")
                .font(Theme.Typography.largeTitle)
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.top, Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.sm)
    }
}

// MARK: - Pending Signals Section

struct PendingSignalsSection: View {
    let signals: [Signal]
    let onSignalTap: (Signal) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            // Section header
            HStack {
                Text("Signals")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                // Badge
                Text("\(signals.count)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.background)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, 2)
                    .background(Theme.Colors.error)
                    .clipShape(Capsule())

                Spacer()
            }
            .padding(.vertical, Theme.Spacing.sm)

            // Signal cards
            ForEach(signals) { signal in
                PendingSignalCard(signal: signal) {
                    onSignalTap(signal)
                }
            }
        }
        .padding(.bottom, Theme.Spacing.md)
    }
}

// MARK: - Pending Signal Card

struct PendingSignalCard: View {
    let signal: Signal
    let onTap: () -> Void

    @State private var pulseOpacity: Double = 0.5
    @State private var isPressed = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                // Pulsing avatar placeholder
                ZStack {
                    Circle()
                        .fill(Theme.Colors.accent.opacity(pulseOpacity * 0.3))
                        .frame(width: 56, height: 56)

                    Circle()
                        .fill(Theme.Colors.surface)
                        .frame(width: 48, height: 48)
                        .overlay {
                            Image(systemName: "person.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text("New signal")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    HStack(spacing: Theme.Spacing.xxs) {
                        if signal.audioMemeId != nil {
                            Image(systemName: "waveform")
                                .font(.system(size: 12))
                        }
                        Text(timeAgo(signal.sentAt))
                            .font(Theme.Typography.caption)
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                }

                Spacer()

                // Action indicator
                Text("View")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.accent)
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(Theme.Colors.accent.opacity(0.2), lineWidth: 1)
            }
            .scaleEffect(isPressed ? 0.98 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulseOpacity = 1
            }
        }
    }

    private func timeAgo(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Conversations Section

struct ConversationsSection: View {
    let conversations: [Conversation]
    let onConversationTap: (Conversation) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            // Section header
            Text("Chats")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.vertical, Theme.Spacing.sm)

            ForEach(conversations) { conversation in
                ConversationRow(conversation: conversation) {
                    onConversationTap(conversation)
                }
            }
        }
    }
}

// MARK: - Conversation Row

struct ConversationRow: View {
    let conversation: Conversation
    let onTap: () -> Void

    @State private var otherUser: User?
    @State private var isPressed = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                // Avatar
                AvatarView(
                    url: otherUser?.photoURL,
                    size: 52,
                    isPremium: otherUser?.isPremium ?? false
                )

                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(otherUser?.name ?? "Match")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("Tap to continue chatting")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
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
            .scaleEffect(isPressed ? 0.98 : 1)
        }
        .buttonStyle(PressableButtonStyle(isPressed: $isPressed))
    }
}

// MARK: - Empty Messages View

struct EmptyMessagesView: View {
    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(Theme.Colors.accent.opacity(0.05))
                    .frame(width: 160, height: 160)
                    .blur(radius: 30)

                Circle()
                    .fill(Theme.Colors.surface)
                    .frame(width: 100, height: 100)
                    .overlay {
                        Image(systemName: "message")
                            .font(.system(size: 40, weight: .light))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
            }
            .scaleEffect(hasAppeared ? 1 : 0.9)
            .opacity(hasAppeared ? 1 : 0)

            // Text
            VStack(spacing: Theme.Spacing.sm) {
                Text("No messages yet")
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("When someone accepts your signal\nor you accept theirs, you'll chat here")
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

// MARK: - Preview

#Preview {
    MessagesView()
        .environment(AppState())
        .environment(Router())
}
