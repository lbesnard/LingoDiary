import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'l10n/app_localizations.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/day_screen.dart';
import 'screens/diary_screen.dart';
import 'screens/lessons_screen.dart';
import 'screens/review_menu_screen.dart';
import 'screens/review_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/player_screen.dart';
import 'screens/stats_screen.dart';
import 'widgets/scaled_app.dart';
import 'widgets/status_banners.dart';
import 'services/app_settings.dart';
import 'services/auth_service.dart';
import 'services/sync_manager.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    // Not awaited: the first frame does not need it.
    unawaited(WakelockPlus.enable().catchError(
        (Object e) => debugPrint('Cannot keep the screen on: $e')));
  }
  SyncManager.instance.startConnectivityWatch();
  // The secure storage of a phone can be slow, so load behind a spinner.
  runApp(StartGate(
    ready: Future.wait([AppSettings.instance.load(), AuthService.getToken()]),
    child: const LingoDiaryApp(),
  ));
}

final _router = GoRouter(
  initialLocation: '/',
  // Shows the login page as soon as the server ends the session.
  refreshListenable: AuthService.sessionEnded,
  redirect: (context, state) async {
    final token = await AuthService.getToken();
    final isLogin = state.matchedLocation == '/login';
    if (token == null) return isLogin ? null : '/login';
    return isLogin ? '/' : null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    ShellRoute(
      builder: (context, state, child) =>
          MainShell(location: state.matchedLocation, child: child),
      routes: [
        GoRoute(path: '/', pageBuilder: _tab(const HomeScreen())),
        GoRoute(path: '/review', pageBuilder: _tab(const ReviewMenuScreen())),
        GoRoute(path: '/lessons', pageBuilder: _tab(const LessonsScreen())),
        GoRoute(path: '/diary', pageBuilder: _tab(const DiaryScreen())),
      ],
    ),
    // Full-screen pages, without the navigation bar.
    GoRoute(
      path: '/review/sentences',
      builder: (_, __) => const ReviewScreen(mode: ReviewMode.sentences),
    ),
    GoRoute(
      path: '/review/translation',
      builder: (_, __) => const ReviewScreen(mode: ReviewMode.translation),
    ),
    GoRoute(
      path: '/lessons/player',
      // The lesson is not part of the URL, so a reload can lose it.
      redirect: (_, state) => state.extra is Map ? null : '/lessons',
      builder: (_, state) => PlayerScreen(
          lesson: (state.extra as Map).cast<String, dynamic>()),
    ),
    GoRoute(
      path: '/diary/day/:date',
      builder: (_, state) => DayScreen(date: state.pathParameters['date']!),
    ),
    GoRoute(path: '/stats', builder: (_, __) => const StatsScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
  ],
);

/// The main pages replace each other without an animation.
GoRouterPageBuilder _tab(Widget child) =>
    (_, state) => NoTransitionPage(key: state.pageKey, child: child);

/// Shows the logo and a spinner until [ready] has finished, then [child].
class StartGate extends StatelessWidget {
  final Future<void> ready;
  final Widget child;
  const StartGate({super.key, required this.ready, required this.child});

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: ready,
        builder: (context, snapshot) =>
            snapshot.connectionState == ConnectionState.done
                ? child
                : MaterialApp(
                    theme: buildTheme(Brightness.light),
                    darkTheme: buildTheme(Brightness.dark),
                    home: Scaffold(
                      body: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset('assets/icon/app_logo.png',
                                width: 80, height: 80),
                            const SizedBox(height: 24),
                            const CircularProgressIndicator(),
                          ],
                        ),
                      ),
                    ),
                  ),
      );
}

class LingoDiaryApp extends StatelessWidget {
  const LingoDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) => MaterialApp.router(
        title: 'LingoDiary',
        routerConfig: _router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: AppSettings.instance.themeMode,
        builder: (context, child) => ScaledApp(child: child ?? Container()),
      ),
    );
  }
}

/// The navigation bar and the status banners around the main pages.
class MainShell extends StatelessWidget {
  final String location;
  final Widget child;
  const MainShell({super.key, required this.location, required this.child});

  static const _paths = ['/', '/review', '/lessons', '/diary'];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final index = _paths.indexOf(location);
    return Scaffold(
      body: child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SyncBanner(),
          const GenerationBanner(),
          NavigationBar(
            height: 68,
            selectedIndex: index < 0 ? 0 : index,
            onDestinationSelected: (i) => context.go(_paths[i]),
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: l10n.navHome),
              NavigationDestination(
                  icon: const Icon(Icons.quiz_outlined),
                  selectedIcon: const Icon(Icons.quiz),
                  label: l10n.navReview),
              NavigationDestination(
                  icon: const Icon(Icons.headphones_outlined),
                  selectedIcon: const Icon(Icons.headphones),
                  label: l10n.navLessons),
              NavigationDestination(
                  icon: const Icon(Icons.book_outlined),
                  selectedIcon: const Icon(Icons.book),
                  label: l10n.navDiary),
            ],
          ),
        ],
      ),
    );
  }
}
