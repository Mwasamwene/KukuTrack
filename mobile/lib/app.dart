import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_theme.dart';
import 'navigation/main_shell.dart';
import 'providers/auth_provider.dart';
import 'providers/sync_provider.dart';
import 'screens/auth/login_screen.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    // Sync on every transition into an authenticated session — not just a
    // fresh login button-press. Without this, an app restart that silently
    // restores a cached session (see AuthNotifier._init()) never re-syncs,
    // so anything created elsewhere (e.g. a farm on the web portal) stays
    // invisible until the user explicitly logs out and back in.
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.isAuthenticated && previous?.isAuthenticated != true) {
        ref.read(syncProvider.notifier).syncNow();
      }
    });

    return MaterialApp(
      title: 'KukuTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: auth.isLoading
          ? const _SplashScreen()
          : auth.isAuthenticated
              ? const MainShell()
              : const LoginScreen(),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
