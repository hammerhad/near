import SwiftUI

// MARK: - Chat View

struct ChatView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    let conversation: Conversation

    @State private var messages: [Message] = []
    @State private var inputText = ""
    @State private var isLoading = true
    @State private var isSending = false
    @State private var showMemePicker = false
    @State private var otherUser: User?

    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Messages
                    if isLoading {
                        Spacer()
                        ProgressView()
                            .tint(Theme.Colors.textSecondary)
                        Spacer()
                    } else if messages.isEmpty {
                        EmptyChatView()
                    } else {
                        MessageListView(
                            messages: messages,
                            currentUserId: appState.currentUser?.id ?? ""
                        )
                    }

                    // Input bar
                    ChatInputBar(
                        text: $inputText,
                        isFocused: $isInputFocused,
                        isSending: isSending,
                        onSend: sendTextMessage,
                        onMeme: { showMemePicker = true }
                    )
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    ChatHeaderView(user: otherUser)
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        router.dismissFullScreen()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
            }
        }
        .sheet(isPresented: $showMemePicker) {
            AudioMemePickerSheet(selectedMeme: .constant(nil)) { meme in
                sendMemeMessage(meme)
            }
        }
        .task {
            await loadChat()
        }
    }

    private func loadChat() async {
        do {
            // Load messages
            let loadedMessages = try await SupabaseService.shared.getMessages(
                conversationId: conversation.id
            )

            // Load other user info
            if let otherId = conversation.otherParticipant(excluding: appState.currentUser?.id ?? "") {
                // In real app, fetch user details
                otherUser = User(id: otherId, name: "Match", age: 25)
            }

            await MainActor.run {
                messages = loadedMessages.reversed()
                isLoading = false
            }

            // Subscribe to new messages
            SupabaseService.shared.subscribeToMessages(conversationId: conversation.id) { message in
                Task { @MainActor in
                    if !messages.contains(where: { $0.id == message.id }) {
                        withAnimation(Theme.Animations.quick) {
                            messages.append(message)
                        }
                        Theme.Haptics.soft()
                    }
                }
            }
        } catch {
            await MainActor.run {
                isLoading = false
            }
        }
    }

    private func sendTextMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }

        inputText = ""
        isSending = true
        Theme.Haptics.light()

        Task {
            do {
                let message = try await SupabaseService.shared.sendMessage(
                    conversationId: conversation.id,
                    content: .text(text)
                )

                await MainActor.run {
                    withAnimation(Theme.Animations.quick) {
                        messages.append(message)
                    }
                    isSending = false
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    Theme.Haptics.error()
                }
            }
        }
    }

    private func sendMemeMessage(_ meme: AudioMeme) {
        isSending = true
        Theme.Haptics.medium()

        Task {
            do {
                let message = try await SupabaseService.shared.sendMessage(
                    conversationId: conversation.id,
                    content: .audioMeme(meme.id)
                )

                await MainActor.run {
                    withAnimation(Theme.Animations.quick) {
                        messages.append(message)
                    }
                    isSending = false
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

// MARK: - Chat Header View

struct ChatHeaderView: View {
    let user: User?

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            if let user = user {
                AvatarView(url: user.photoURL, size: 32, isPremium: user.isPremium)

                Text(user.name)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }
        }
    }
}

// MARK: - Message List View

struct MessageListView: View {
    let messages: [Message]
    let currentUserId: String

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Theme.Spacing.sm) {
                    ForEach(messages) { message in
                        ChatMessageView(
                            message: message,
                            isFromMe: message.senderId == currentUserId
                        )
                        .id(message.id)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.md)
            }
            .scrollIndicators(.hidden)
            .onChange(of: messages.count) { _, _ in
                if let lastMessage = messages.last {
                    withAnimation(Theme.Animations.quick) {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
        }
    }
}

// MARK: - Chat Message View

struct ChatMessageView: View {
    let message: Message
    let isFromMe: Bool

    @State private var hasAppeared = false

    var body: some View {
        HStack {
            if isFromMe { Spacer(minLength: 60) }

            switch message.content {
            case .text(let text):
                TextMessageBubble(text: text, isFromMe: isFromMe)

            case .audioMeme(let memeId):
                AudioMemeBubble(memeId: memeId, isFromMe: isFromMe)
            }

            if !isFromMe { Spacer(minLength: 60) }
        }
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 10)
        .onAppear {
            withAnimation(Theme.Animations.quick) {
                hasAppeared = true
            }
        }
    }
}

// MARK: - Text Message Bubble

struct TextMessageBubble: View {
    let text: String
    let isFromMe: Bool

    var body: some View {
        Text(text)
            .font(Theme.Typography.body)
            .foregroundStyle(isFromMe ? Theme.Colors.background : Theme.Colors.textPrimary)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(isFromMe ? Theme.Colors.accent : Theme.Colors.surface)
            .clipShape(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
            )
    }
}

// MARK: - Audio Meme Bubble

struct AudioMemeBubble: View {
    let memeId: String
    let isFromMe: Bool

    @State private var isPlaying = false

    var body: some View {
        Button(action: {
            Theme.Haptics.light()
            isPlaying.toggle()
        }) {
            HStack(spacing: Theme.Spacing.sm) {
                // Play button
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isFromMe ? Theme.Colors.background : Theme.Colors.textPrimary)
                    .frame(width: 28, height: 28)
                    .background(isFromMe
                                ? Theme.Colors.background.opacity(0.2)
                                : Theme.Colors.surfaceElevated)
                    .clipShape(Circle())

                // Mini waveform
                HStack(spacing: 2) {
                    ForEach(0..<12, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 1)
                            .fill(isFromMe
                                  ? Theme.Colors.background.opacity(0.6)
                                  : Theme.Colors.textSecondary)
                            .frame(width: 2)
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
                .frame(width: 50, height: 16)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(isFromMe ? Theme.Colors.accent : Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Chat Input Bar

struct ChatInputBar: View {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    let isSending: Bool
    let onSend: () -> Void
    let onMeme: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            // Meme button
            Button(action: onMeme) {
                Image(systemName: "waveform")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .frame(width: 44, height: 44)
            }

            // Text field
            TextField("Message", text: $text, axis: .vertical)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.sm)
                .background(Theme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                .focused(isFocused)
                .lineLimit(1...4)

            // Send button
            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(canSend ? Theme.Colors.background : Theme.Colors.textTertiary)
                    .frame(width: 36, height: 36)
                    .background(canSend ? Theme.Colors.accent : Theme.Colors.surfaceElevated)
                    .clipShape(Circle())
            }
            .disabled(!canSend || isSending)
            .animation(Theme.Animations.quick, value: canSend)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Colors.background)
    }

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Empty Chat View

struct EmptyChatView: View {
    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()

            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(Theme.Colors.textTertiary)

            Text("Start the conversation")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textSecondary)

            Spacer()
        }
    }
}

// MARK: - Preview

#Preview {
    ChatView(
        conversation: Conversation(
            id: "1",
            participants: ["me", "them"],
            createdAt: Date()
        )
    )
    .environment(AppState())
    .environment(Router())
}
