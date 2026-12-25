import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_repository.dart';
import '../auth/auth_screens.dart';
import '../dashboard/dashboard_screen.dart';
import '../dashboard/luna_ai_screen.dart';
import '../dashboard/sexual_health_screen.dart';
import '../dashboard/support_categories_screen.dart';
import '../dashboard/support_topic_screen.dart';
import '../dashboard/period_support_screen.dart';
import '../dashboard/sexual_support_screen.dart';
import '../auth/onboarding_screen.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshListenable(ref);
  final router = GoRouter(
    initialLocation: AppRoutes.welcome,
    refreshListenable: refresh,
    routes: [
      GoRoute(path: '/', redirect: (context, state) => AppRoutes.welcome),
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: 'reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.lunaAi,
        name: 'luna-ai',
        builder: (context, state) => const LunaAiScreen(),
      ),
      GoRoute(
        path: AppRoutes.sexualHealth,
        name: 'sexual-health',
        builder: (context, state) => const SexualHealthScreen(),
      ),
      GoRoute(
        path: AppRoutes.support,
        name: 'support',
        builder: (context, state) => const SupportCategoriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.periodSupport,
        name: 'period-support',
        builder: (context, state) => const PeriodSupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.sexualSupport,
        name: 'sexual-support',
        builder: (context, state) => const SexualSupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.healthEmotionSupport,
        name: 'health-emotion-support',
        builder: (context, state) =>
            const SupportTopicScreen(title: 'Health and Emotion Support'),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => OnboardingScreen(
          fromProfile: state.uri.queryParameters['from'] == 'profile',
        ),
      ),
    ],
    redirect: (context, state) {
      final location = state.matchedLocation;
      final fromProfile = state.uri.queryParameters['from'] == 'profile';
      if (location == AppRoutes.resetPassword) return null;
      final auth = ref.read(authStateProvider);
      final repository = ref.read(authRepositoryProvider);
      final signedIn =
          auth.valueOrNull != null || repository.currentUser != null;
      final isPublicAuthRoute = {
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
      }.contains(location);
      // Onboarding is optional and offered only to newly registered accounts.
      // Existing accounts without this flag go straight to the dashboard.
      final onboardingPending =
          repository.currentUser != null &&
          (() {
            try {
              return Supabase
                      .instance
                      .client
                      .auth
                      .currentUser
                      ?.userMetadata?['onboarding_completed'] ==
                  false;
            } on Object {
              return false;
            }
          })();

      if (location == AppRoutes.dashboard && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.lunaAi && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.sexualHealth && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.support && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.periodSupport && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.sexualSupport && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.healthEmotionSupport && !signedIn) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.onboarding && !signedIn) {
        return AppRoutes.login;
      }
      if (signedIn && isPublicAuthRoute) return AppRoutes.dashboard;
      if (signedIn && onboardingPending && location != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }
      if (signedIn &&
          !onboardingPending &&
          location == AppRoutes.onboarding &&
          !fromProfile) {
        return AppRoutes.dashboard;
      }
      return null;
    },
  );

  StreamSubscription<AuthState>? recoverySubscription;
  try {
    recoverySubscription = Supabase.instance.client.auth.onAuthStateChange
        .listen((data) {
          if (data.event == AuthChangeEvent.passwordRecovery) {
            router.go(AppRoutes.resetPassword);
          }
        });
  } on Object {
    recoverySubscription = null;
  }

  ref.onDispose(() {
    recoverySubscription?.cancel();
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Ref ref) {
    ref.listen(authStateProvider, (previous, next) => notifyListeners());
  }
}
