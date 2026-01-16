import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../services/firebase/auth_service.dart';
import '../services/firebase/firestore_service.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/onboarding_screen.dart';
import '../features/auth/presentation/screens/auth_screen.dart';
import '../features/profile/presentation/screens/profile_setup_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/profile/presentation/screens/edit_profile_screen.dart';
import '../features/nearby/presentation/screens/nearby_screen.dart';
import '../features/nearby/presentation/screens/user_detail_sheet.dart';
import '../features/signals/presentation/screens/signals_screen.dart';
import '../features/signals/presentation/screens/signal_detail_screen.dart';
import '../features/chat/presentation/screens/matches_screen.dart';
import '../features/chat/presentation/screens/chat_screen.dart';
import '../features/premium/presentation/screens/paywall_screen.dart';
import '../features/audio_memes/presentation/screens/meme_picker_screen.dart';
import '../core/animations/page_transitions.dart';

/// Route names
class Routes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String profileSetup = '/profile-setup';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String nearby = '/nearby';
  static const String signals = '/signals';
  static const String signalDetail = '/signal/:id';
  static const String matches = '/matches';
  static const String chat = '/chat/:matchId';
  static const String paywall = '/paywall';
  static const String memePicker = '/meme-picker';
}

/// App router provider
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final isLoading = authState.isLoading;
  final user = authState.value;

  return GoRouter(
    initialLocation: Routes.splash,
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final isLoggedIn = user != null;
      final isSplash = state.matchedLocation == Routes.splash;
      final isOnboarding = state.matchedLocation == Routes.onboarding;
      final isAuth = state.matchedLocation == Routes.auth;
      final isProfileSetup = state.matchedLocation == Routes.profileSetup;

      // Show splash while loading
      if (isLoading) {
        return isSplash ? null : Routes.splash;
      }

      // Not logged in - go to onboarding or auth
      if (!isLoggedIn) {
        if (isSplash || isOnboarding || isAuth) return null;
        return Routes.onboarding;
      }

      // Logged in - check if profile is complete
      if (isLoggedIn) {
        // Check if user has completed profile setup
        final firestore = ref.read(firestoreServiceProvider);
        final userDoc = await firestore.getUser(user.uid);
        final hasProfile = userDoc.exists &&
            userDoc.data()?['profileComplete'] == true;

        if (!hasProfile && !isProfileSetup) {
          return Routes.profileSetup;
        }

        if (hasProfile && (isSplash || isOnboarding || isAuth || isProfileSetup)) {
          return Routes.home;
        }
      }

      return null;
    },
    routes: [
      // Splash
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding
      GoRoute(
        path: Routes.onboarding,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const OnboardingScreen(),
          transitionsBuilder: AppPageTransitions.fadeScale,
        ),
      ),

      // Auth
      GoRoute(
        path: Routes.auth,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const AuthScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Profile Setup
      GoRoute(
        path: Routes.profileSetup,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileSetupScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Home (Nearby - main screen)
      GoRoute(
        path: Routes.home,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const NearbyScreen(),
          transitionsBuilder: AppPageTransitions.fadeScale,
        ),
      ),

      // Profile
      GoRoute(
        path: Routes.profile,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const ProfileScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Edit Profile
      GoRoute(
        path: Routes.editProfile,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const EditProfileScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Signals
      GoRoute(
        path: Routes.signals,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const SignalsScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Signal Detail
      GoRoute(
        path: Routes.signalDetail,
        pageBuilder: (context, state) {
          final signalId = state.pathParameters['id']!;
          return CustomTransitionPage(
            key: state.pageKey,
            child: SignalDetailScreen(signalId: signalId),
            transitionsBuilder: AppPageTransitions.slideFromBottom,
          );
        },
      ),

      // Matches
      GoRoute(
        path: Routes.matches,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const MatchesScreen(),
          transitionsBuilder: AppPageTransitions.slideFromRight,
        ),
      ),

      // Chat
      GoRoute(
        path: Routes.chat,
        pageBuilder: (context, state) {
          final matchId = state.pathParameters['matchId']!;
          return CustomTransitionPage(
            key: state.pageKey,
            child: ChatScreen(matchId: matchId),
            transitionsBuilder: AppPageTransitions.slideFromRight,
          );
        },
      ),

      // Paywall
      GoRoute(
        path: Routes.paywall,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          opaque: false,
          child: const PaywallScreen(),
          transitionsBuilder: AppPageTransitions.slideFromBottom,
        ),
      ),

      // Meme Picker
      GoRoute(
        path: Routes.memePicker,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          opaque: false,
          child: const MemePickerScreen(),
          transitionsBuilder: AppPageTransitions.slideFromBottom,
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.error}'),
      ),
    ),
  );
});

/// Navigation helpers
extension GoRouterExtension on BuildContext {
  void goToHome() => go(Routes.home);
  void goToOnboarding() => go(Routes.onboarding);
  void goToAuth() => go(Routes.auth);
  void goToProfileSetup() => go(Routes.profileSetup);
  void goToProfile() => push(Routes.profile);
  void goToEditProfile() => push(Routes.editProfile);
  void goToSignals() => push(Routes.signals);
  void goToSignalDetail(String id) => push('/signal/$id');
  void goToMatches() => push(Routes.matches);
  void goToChat(String matchId) => push('/chat/$matchId');
  void goToPaywall() => push(Routes.paywall);
  void goToMemePicker() => push(Routes.memePicker);
}
