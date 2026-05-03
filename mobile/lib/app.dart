import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_theme.dart';
import 'navigation/main_shell.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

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
