import SwiftUI

@main
struct IRLApp: App {
    @State private var appState = AppState()
    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(router)
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Root View

struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    var body: some View {
        Group {
            switch appState.authState {
            case .unknown:
                SplashView()
            case .unauthenticated:
                OnboardingView()
            case .authenticated:
                MainTabView()
            }
        }
        .animation(.smooth(duration: 0.4), value: appState.authState)
    }
}

// MARK: - App State

@Observable
final class AppState {
    var authState: AuthState = .unknown
    var currentUser: User?
    var locationPermission: LocationPermission = .notDetermined
    var isPremium: Bool = false

    init() {}
}

enum AuthState: Equatable {
    case unknown
    case unauthenticated
    case authenticated
}

enum LocationPermission {
    case notDetermined
    case denied
    case authorized
}

// MARK: - Router

@Observable
final class Router {
    var path = NavigationPath()
    var presentedSheet: Sheet?
    var presentedFullScreen: FullScreenCover?

    enum Sheet: Identifiable {
        case signalOptions(User)
        case receivedSignal(Signal)
        case audioMemePicker
        case settings

        var id: String {
            switch self {
            case .signalOptions(let user): return "signal-\(user.id)"
            case .receivedSignal(let signal): return "received-\(signal.id)"
            case .audioMemePicker: return "meme-picker"
            case .settings: return "settings"
            }
        }
    }

    enum FullScreenCover: Identifiable {
        case chat(Conversation)
        case profile(User)
        case premium

        var id: String {
            switch self {
            case .chat(let conv): return "chat-\(conv.id)"
            case .profile(let user): return "profile-\(user.id)"
            case .premium: return "premium"
            }
        }
    }

    func dismissSheet() {
        presentedSheet = nil
    }

    func dismissFullScreen() {
        presentedFullScreen = nil
    }
}
