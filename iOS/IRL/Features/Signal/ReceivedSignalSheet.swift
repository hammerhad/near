import SwiftUI

// MARK: - Received Signal Sheet

struct ReceivedSignalSheet: View {
    @Environment(Router.self) private var router

    let signal: Signal

    @State private var sender: User?
    @State private var isLoading = true
    @State private var isResponding = false
    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            Theme.Colors.surface
                .ignoresSafeArea()

            if isLoading {
                ProgressView()
                    .tint(Theme.Colors.textSecondary)
            } else if let sender = sender {
                SignalContentView(
                    sender: sender,
                    signal: signal,
                    isResponding: $isResponding,
                    hasAppeared: $hasAppeared,
                    onAccept: acceptSignal,
                    onIgnore: ignoreSignal
                )
            }
        }
        .task {
            await loadSender()
        }
    }

    private func loadSender() async {
        // In real app, fetch user details from signal.senderId
        // For now, simulate with delay
        try? await Task.sleep(for: .milliseconds(500))

        await MainActor.run {
            sender = User(
                id: signal.senderId,
                name: "Someone",
                age: 25
            )
            isLoading = false
            withAnimation(Theme.Animations.enter) {
                hasAppeared = true
            }
        }
    }

    private func acceptSignal() {
        isResponding = true
        Theme.Haptics.success()

        Task {
            do {
                let conversation = try await SupabaseService.shared.respondToSignal(
                    signalId: signal.id,
                    accept: true
                )

                await MainActor.run {
                    router.dismissSheet()
                    if let conv = conversation {
                        // Open chat
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            router.presentedFullScreen = .chat(conv)
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    isResponding = false
                    Theme.Haptics.error()
                }
            }
        }
    }

    private func ignoreSignal() {
        isResponding = true

        Task {
            do {
                _ = try await SupabaseService.shared.respondToSignal(
                    signalId: signal.id,
                    accept: false
                )

                await MainActor.run {
                    Theme.Haptics.light()
                    router.dismissSheet()
                }
            } catch {
                await MainActor.run {
                    isResponding = false
                    Theme.Haptics.error()
                }
            }
        }
    }
}

// MARK: - Signal Content View

struct SignalContentView: View {
    let sender: User
    let signal: Signal
    @Binding var isResponding: Bool
    @Binding var hasAppeared: Bool
    let onAccept: () -> Void
    let onIgnore: () -> Void

    @State private var pulseScale: CGFloat = 1

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()

            // Profile with pulse
            ZStack {
                // Pulse rings
                ForEach(0..<3) { index in
                    Circle()
                        .stroke(Theme.Colors.accent.opacity(0.15 - Double(index) * 0.04), lineWidth: 1)
                        .frame(
                            width: 140 + CGFloat(index * 40),
                            height: 140 + CGFloat(index * 40)
                        )
                        .scaleEffect(pulseScale)
                }

                AvatarView(url: sender.photoURL, size: 120, isPremium: sender.isPremium)
            }
            .opacity(hasAppeared ? 1 : 0)
            .scaleEffect(hasAppeared ? 1 : 0.8)
            .onAppear {
                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                    pulseScale = 1.1
                }
            }

            // Info
            VStack(spacing: Theme.Spacing.sm) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(sender.name)
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(sender.age)")
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                Text("sent you a signal")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)

                if let bio = sender.bio {
                    Text(bio)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, Theme.Spacing.xs)
                }
            }
            .offset(y: hasAppeared ? 0 : 20)
            .opacity(hasAppeared ? 1 : 0)

            // Audio meme if present
            if let memeId = signal.audioMemeId {
                AudioMemePlayer(memeId: memeId)
                    .offset(y: hasAppeared ? 0 : 20)
                    .opacity(hasAppeared ? 1 : 0)
            }

            Spacer()

            // Actions
            VStack(spacing: Theme.Spacing.md) {
                PrimaryButton(
                    "Accept",
                    icon: "checkmark",
                    isLoading: isResponding
                ) {
                    onAccept()
                }

                SecondaryButton("Ignore", icon: "xmark") {
                    onIgnore()
                }
                .disabled(isResponding)
                .opacity(isResponding ? 0.5 : 1)

                Text("Ignoring is permanent. No second chances.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .offset(y: hasAppeared ? 0 : 30)
            .opacity(hasAppeared ? 1 : 0)

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }
}

// MARK: - Audio Meme Player

struct AudioMemePlayer: View {
    let memeId: String

    @State private var isPlaying = false
    @State private var progress: Double = 0
    @State private var audioMeme: AudioMeme?

    var body: some View {
        Button(action: togglePlayback) {
            HStack(spacing: Theme.Spacing.md) {
                // Play/Pause button
                ZStack {
                    Circle()
                        .fill(Theme.Colors.surfaceElevated)
                        .frame(width: 48, height: 48)

                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                // Waveform + progress
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    // Waveform visualization
                    GeometryReader { geometry in
                        HStack(spacing: 2) {
                            ForEach(0..<30, id: \.self) { index in
                                let barProgress = Double(index) / 30.0
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(barProgress <= progress
                                          ? Theme.Colors.accent
                                          : Theme.Colors.textTertiary.opacity(0.3))
                                    .frame(width: 3)
                                    .scaleEffect(
                                        y: isPlaying ? CGFloat.random(in: 0.3...1) : 0.5,
                                        anchor: .center
                                    )
                                    .animation(
                                        isPlaying
                                            ? .easeInOut(duration: 0.15).repeatForever()
                                            : .easeOut(duration: 0.2),
                                        value: isPlaying
                                    )
                            }
                        }
                    }
                    .frame(height: 24)

                    // Label
                    if let meme = audioMeme {
                        Text("\(meme.category.emoji) \(meme.name)")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }

                Spacer()
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(Theme.Colors.textTertiary.opacity(0.1), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .task {
            await loadMeme()
        }
    }

    private func loadMeme() async {
        // Load meme details
        // In real app, fetch from SupabaseService
    }

    private func togglePlayback() {
        Theme.Haptics.light()
        isPlaying.toggle()

        if isPlaying {
            // Simulate playback progress
            Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { timer in
                if progress >= 1 {
                    timer.invalidate()
                    isPlaying = false
                    progress = 0
                } else {
                    progress += 0.05
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ReceivedSignalSheet(
        signal: Signal(
            id: "1",
            senderId: "user1",
            receiverId: "me",
            audioMemeId: "meme1",
            sentAt: Date(),
            expiresAt: Date().addingTimeInterval(3600),
            status: .pending
        )
    )
    .environment(Router())
}
