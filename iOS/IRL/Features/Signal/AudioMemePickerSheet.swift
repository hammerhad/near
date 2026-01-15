import SwiftUI
import AVFoundation

// MARK: - Audio Meme Picker Sheet

struct AudioMemePickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedMeme: AudioMeme?
    var onSelect: ((AudioMeme) -> Void)?

    @State private var memes: [AudioMeme] = []
    @State private var selectedCategory: AudioMeme.Category?
    @State private var isLoading = true
    @State private var playingMemeId: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.surface
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Category filter
                    CategoryFilterView(selectedCategory: $selectedCategory)

                    if isLoading {
                        Spacer()
                        ProgressView()
                            .tint(Theme.Colors.textSecondary)
                        Spacer()
                    } else {
                        // Meme grid
                        ScrollView {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: Theme.Spacing.sm),
                                    GridItem(.flexible(), spacing: Theme.Spacing.sm)
                                ],
                                spacing: Theme.Spacing.sm
                            ) {
                                ForEach(filteredMemes) { meme in
                                    AudioMemeCard(
                                        meme: meme,
                                        isPlaying: playingMemeId == meme.id,
                                        isSelected: selectedMeme?.id == meme.id
                                    ) {
                                        togglePlayback(meme)
                                    } onSelect: {
                                        selectMeme(meme)
                                    }
                                }
                            }
                            .padding(Theme.Spacing.md)
                        }
                        .scrollIndicators(.hidden)
                    }
                }
            }
            .navigationTitle("Voice Memes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    if selectedMeme != nil {
                        Button("Done") {
                            if let meme = selectedMeme, let callback = onSelect {
                                callback(meme)
                            }
                            dismiss()
                        }
                        .foregroundStyle(Theme.Colors.accent)
                    }
                }
            }
        }
        .task {
            await loadMemes()
        }
    }

    private var filteredMemes: [AudioMeme] {
        if let category = selectedCategory {
            return memes.filter { $0.category == category }
        }
        return memes
    }

    private func loadMemes() async {
        do {
            let loaded = try await SupabaseService.shared.getAudioMemes()
            await MainActor.run {
                memes = loaded
                isLoading = false
            }
        } catch {
            // Load sample memes for demo
            await MainActor.run {
                memes = sampleMemes
                isLoading = false
            }
        }
    }

    private func togglePlayback(_ meme: AudioMeme) {
        Theme.Haptics.light()
        if playingMemeId == meme.id {
            playingMemeId = nil
        } else {
            playingMemeId = meme.id
            // Auto-stop after duration
            DispatchQueue.main.asyncAfter(deadline: .now() + meme.duration) {
                if playingMemeId == meme.id {
                    playingMemeId = nil
                }
            }
        }
    }

    private func selectMeme(_ meme: AudioMeme) {
        Theme.Haptics.medium()
        if selectedMeme?.id == meme.id {
            selectedMeme = nil
        } else {
            selectedMeme = meme
            if let callback = onSelect {
                callback(meme)
                dismiss()
            }
        }
    }

    private var sampleMemes: [AudioMeme] {
        [
            AudioMeme(id: "1", name: "Hey there", category: .answer, audioURL: URL(string: "https://example.com/1.mp3")!, duration: 2.0, waveform: nil),
            AudioMeme(id: "2", name: "What's up", category: .answer, audioURL: URL(string: "https://example.com/2.mp3")!, duration: 1.5, waveform: nil),
            AudioMeme(id: "3", name: "Maybe later", category: .deflect, audioURL: URL(string: "https://example.com/3.mp3")!, duration: 2.5, waveform: nil),
            AudioMeme(id: "4", name: "Not now", category: .deflect, audioURL: URL(string: "https://example.com/4.mp3")!, duration: 1.8, waveform: nil),
            AudioMeme(id: "5", name: "Oh really?", category: .playful, audioURL: URL(string: "https://example.com/5.mp3")!, duration: 2.0, waveform: nil),
            AudioMeme(id: "6", name: "Smooth", category: .playful, audioURL: URL(string: "https://example.com/6.mp3")!, duration: 1.5, waveform: nil),
            AudioMeme(id: "7", name: "Drama!", category: .dramatic, audioURL: URL(string: "https://example.com/7.mp3")!, duration: 3.0, waveform: nil),
            AudioMeme(id: "8", name: "Wow", category: .dramatic, audioURL: URL(string: "https://example.com/8.mp3")!, duration: 2.0, waveform: nil),
        ]
    }
}

// MARK: - Category Filter View

struct CategoryFilterView: View {
    @Binding var selectedCategory: AudioMeme.Category?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.xs) {
                // All category
                CategoryChip(
                    title: "All",
                    emoji: nil,
                    isSelected: selectedCategory == nil
                ) {
                    withAnimation(Theme.Animations.quick) {
                        selectedCategory = nil
                    }
                }

                ForEach(AudioMeme.Category.allCases, id: \.self) { category in
                    CategoryChip(
                        title: category.displayName,
                        emoji: category.emoji,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(Theme.Animations.quick) {
                            selectedCategory = category
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
        }
        .background(Theme.Colors.background)
    }
}

// MARK: - Category Chip

struct CategoryChip: View {
    let title: String
    let emoji: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            Theme.Haptics.selection()
            action()
        }) {
            HStack(spacing: Theme.Spacing.xxs) {
                if let emoji = emoji {
                    Text(emoji)
                        .font(.system(size: 14))
                }
                Text(title)
                    .font(Theme.Typography.subheadline)
            }
            .foregroundStyle(isSelected ? Theme.Colors.background : Theme.Colors.textSecondary)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.xs)
            .background(isSelected ? Theme.Colors.accent : Theme.Colors.surface)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Audio Meme Card

struct AudioMemeCard: View {
    let meme: AudioMeme
    let isPlaying: Bool
    let isSelected: Bool
    let onPlay: () -> Void
    let onSelect: () -> Void

    @State private var isPressed = false

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            // Play button with waveform
            Button(action: onPlay) {
                ZStack {
                    // Background
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.surfaceElevated)
                        .frame(height: 80)

                    // Waveform visualization
                    HStack(spacing: 2) {
                        ForEach(0..<16, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 1)
                                .fill(isPlaying
                                      ? Theme.Colors.accent
                                      : Theme.Colors.textTertiary.opacity(0.4))
                                .frame(width: 3)
                                .scaleEffect(
                                    y: isPlaying
                                        ? CGFloat.random(in: 0.3...1)
                                        : CGFloat(meme.waveform?[safe: index] ?? Float.random(in: 0.3...0.8)),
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
                    .frame(height: 40)

                    // Play overlay
                    if !isPlaying {
                        Circle()
                            .fill(Theme.Colors.background.opacity(0.8))
                            .frame(width: 36, height: 36)
                            .overlay {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                            }
                    }
                }
            }
            .buttonStyle(.plain)

            // Info + select
            Button(action: onSelect) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(meme.name)
                            .font(Theme.Typography.subheadline)
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Text("\(meme.category.emoji) \(String(format: "%.1fs", meme.duration))")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }

                    Spacer()

                    // Selection indicator
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.textTertiary)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.Spacing.sm)
        .background(isSelected ? Theme.Colors.accentSoft : Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .stroke(isSelected
                        ? Theme.Colors.accent.opacity(0.3)
                        : Theme.Colors.textTertiary.opacity(0.1),
                        lineWidth: 1)
        }
        .scaleEffect(isPressed ? 0.97 : 1)
    }
}

// MARK: - Array Safe Index

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Preview

#Preview {
    AudioMemePickerSheet(selectedMeme: .constant(nil))
}
