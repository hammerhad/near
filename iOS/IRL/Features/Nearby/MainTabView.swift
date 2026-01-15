import SwiftUI

// MARK: - Main Tab View

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    @State private var selectedTab: Tab = .nearby
    @State private var pendingSignals: [Signal] = []

    enum Tab: Int, CaseIterable {
        case nearby
        case messages
        case profile

        var icon: String {
            switch self {
            case .nearby: return "location.fill"
            case .messages: return "message.fill"
            case .profile: return "person.fill"
            }
        }

        var label: String {
            switch self {
            case .nearby: return "Nearby"
            case .messages: return "Messages"
            case .profile: return "Profile"
            }
        }
    }

    var body: some View {
        ZStack {
            Theme.Colors.background
                .ignoresSafeArea()

            // Tab content
            TabView(selection: $selectedTab) {
                NearbyView()
                    .tag(Tab.nearby)

                MessagesView()
                    .tag(Tab.messages)

                ProfileView()
                    .tag(Tab.profile)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Custom tab bar
            VStack {
                Spacer()
                CustomTabBar(
                    selectedTab: $selectedTab,
                    pendingCount: pendingSignals.count
                )
            }
        }
        .sheet(item: Binding(
            get: { router.presentedSheet },
            set: { router.presentedSheet = $0 }
        )) { sheet in
            sheetContent(for: sheet)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.Colors.surface)
        }
        .fullScreenCover(item: Binding(
            get: { router.presentedFullScreen },
            set: { router.presentedFullScreen = $0 }
        )) { cover in
            fullScreenContent(for: cover)
        }
        .task {
            await loadPendingSignals()
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: Router.Sheet) -> some View {
        switch sheet {
        case .signalOptions(let user):
            SignalOptionsSheet(user: user)
        case .receivedSignal(let signal):
            // Fetch sender info and show
            ReceivedSignalSheet(signal: signal)
        case .audioMemePicker:
            AudioMemePickerSheet()
        case .settings:
            SettingsSheet()
        }
    }

    @ViewBuilder
    private func fullScreenContent(for cover: Router.FullScreenCover) -> some View {
        switch cover {
        case .chat(let conversation):
            ChatView(conversation: conversation)
        case .profile(let user):
            ProfileDetailView(user: user)
        case .premium:
            PremiumView()
        }
    }

    private func loadPendingSignals() async {
        do {
            pendingSignals = try await SupabaseService.shared.getPendingSignals()
        } catch {
            print("Failed to load pending signals: \(error)")
        }
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selectedTab: MainTabView.Tab
    let pendingCount: Int

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTabView.Tab.allCases, id: \.self) { tab in
                TabBarButton(
                    tab: tab,
                    isSelected: selectedTab == tab,
                    badgeCount: tab == .messages ? pendingCount : 0
                ) {
                    Theme.Haptics.selection()
                    withAnimation(Theme.Animations.quick) {
                        selectedTab = tab
                    }
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .background {
            Capsule()
                .fill(Theme.Colors.surface)
                .overlay {
                    Capsule()
                        .stroke(Theme.Colors.textTertiary.opacity(0.1), lineWidth: 1)
                }
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.sm)
    }
}

// MARK: - Tab Bar Button

struct TabBarButton: View {
    let tab: MainTabView.Tab
    let isSelected: Bool
    let badgeCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Theme.Spacing.xxs) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: tab.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(isSelected
                                         ? Theme.Colors.textPrimary
                                         : Theme.Colors.textTertiary)
                        .frame(width: 44, height: 32)

                    if badgeCount > 0 {
                        Circle()
                            .fill(Theme.Colors.error)
                            .frame(width: 8, height: 8)
                            .offset(x: 2, y: 2)
                    }
                }

                Text(tab.label)
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(isSelected
                                     ? Theme.Colors.textPrimary
                                     : Theme.Colors.textTertiary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    MainTabView()
        .environment(AppState())
        .environment(Router())
}
