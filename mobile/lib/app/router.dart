import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/services/providers.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/sign_up_page.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/conference/presentation/create_conference_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/meetings/presentation/meeting_detail_page.dart';
import '../features/meetings/presentation/meetings_page.dart';
import '../features/recorder/presentation/recorder_page.dart';
import '../features/settings/presentation/settings_page.dart';
import 'routes.dart';

/// Provider for the app router. Auth state drives redirects.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: NimiteimRoutes.home,
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final isAuthenticated = auth.isAuthenticated;
      final isUnknown = auth.status == AuthStatus.unknown;
      final location = state.matchedLocation;
      final isAuthRoute =
          location == NimiteimRoutes.login || location == NimiteimRoutes.signUp;

      // While session restoration is in flight, show the splash route.
      if (isUnknown) {
        return isAuthRoute || location == NimiteimRoutes.splash
            ? null
            : NimiteimRoutes.splash;
      }

      if (location == NimiteimRoutes.splash) {
        return NimiteimRoutes.home;
      }

      // A recording does not require an account. Login stays available.
      if (isAuthenticated && isAuthRoute) {
        return NimiteimRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: NimiteimRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: NimiteimRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: NimiteimRoutes.signUp,
        builder: (context, state) => const SignUpPage(),
      ),
      // Authenticated area uses a shell with bottom navigation.
      ShellRoute(
        builder: (context, state, child) => _MainShell(child: child),
        routes: [
          GoRoute(
            path: NimiteimRoutes.home,
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: NimiteimRoutes.meetings,
            builder: (context, state) => const MeetingsPage(),
          ),
          GoRoute(
            path: NimiteimRoutes.meetingDetail,
            builder: (context, state) => MeetingDetailPage(
              meetingId: state.pathParameters['id']!,
              segmentId: state.uri.queryParameters['line'],
            ),
          ),
          GoRoute(
            path: NimiteimRoutes.settings,
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
      // Full-screen routes outside the bottom-nav shell.
      GoRoute(
        path: NimiteimRoutes.record,
        builder: (context, state) => const RecorderPage(),
      ),
      GoRoute(
        path: NimiteimRoutes.conferenceNew,
        builder: (context, state) => const CreateConferencePage(),
      ),
      GoRoute(
        path: NimiteimRoutes.conferenceRoom,
        builder: (context, state) =>
            CreateConferencePage(meetingId: state.pathParameters['id']),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.matchedLocation}')),
    ),
  );
});

/// Bridges Riverpod auth state changes into GoRouter's refresh signal.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    _sub = ref.listen(authControllerProvider, (_, _) => notifyListeners());
  }

  late final ProviderSubscription _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

/// Shell hosting the bottom navigation (Home, Meetings, Settings).
class _MainShell extends StatelessWidget {
  const _MainShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final index = switch (location) {
      NimiteimRoutes.home => 0,
      NimiteimRoutes.meetings => 1,
      NimiteimRoutes.settings => 2,
      _ when location.startsWith('/meetings/') => 1,
      _ => 0,
    };

    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) {
          switch (i) {
            case 0:
              context.go(NimiteimRoutes.home);
            case 1:
              context.go(NimiteimRoutes.meetings);
            case 2:
              context.go(NimiteimRoutes.settings);
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            activeIcon: Icon(Icons.list_alt),
            label: 'Meetings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
