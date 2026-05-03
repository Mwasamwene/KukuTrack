import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sync_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final ok = await ref.read(authProvider.notifier).login(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
    if (ok && mounted) {
      // Trigger initial sync after login
      ref.read(syncProvider.notifier).syncNow();
    }
  }

  Future<void> _offline() async {
    await ref.read(authProvider.notifier).useOfflineMode();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: context.hPad, vertical: context.r(32)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: context.r(24)),

              // Logo / branding
              Center(
                child: Column(
                  children: [
                    Container(
                      width: context.r(72),
                      height: context.r(72),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: Center(
                        child: Text('🐔', style: TextStyle(fontSize: context.sp(36))),
                      ),
                    ),
                    SizedBox(height: context.r(14)),
                    Text(
                      'KukuTrack',
                      style: TextStyle(
                        fontSize: context.sp(26),
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: context.r(4)),
                    Text(
                      'Poultry Farm Management',
                      style: TextStyle(fontSize: context.sp(13), color: AppColors.n500),
                    ),
                  ],
                ),
              ),

              SizedBox(height: context.r(40)),

              Text(
                'Sign In',
                style: TextStyle(
                  fontSize: context.sp(20),
                  fontWeight: FontWeight.w700,
                  color: AppColors.n900,
                ),
              ),
              SizedBox(height: context.r(4)),
              Text(
                'Connect to sync data across devices',
                style: TextStyle(fontSize: context.sp(12), color: AppColors.n500),
              ),
              SizedBox(height: context.r(24)),

              // Error banner
              if (auth.error != null) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                      horizontal: context.r(14), vertical: context.r(11)),
                  margin: EdgeInsets.only(bottom: context.r(16)),
                  decoration: BoxDecoration(
                    color: AppColors.redBg,
                    border: Border.all(color: AppColors.redBorder),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    auth.error!,
                    style: TextStyle(
                        fontSize: context.sp(12),
                        color: AppColors.red,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],

              // Email field
              _Label('Email', context),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(
                  hintText: 'admin@kukutrack.com',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                ),
              ),
              SizedBox(height: context.r(14)),

              // Password field
              _Label('Password', context),
              TextFormField(
                controller: _passCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: GestureDetector(
                    onTap: () => setState(() => _obscure = !_obscure),
                    child: Icon(
                      _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.n400,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) => _login(),
              ),
              SizedBox(height: context.r(24)),

              // Login button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: auth.isLoading ? null : _login,
                  child: auth.isLoading
                      ? SizedBox(
                          height: context.r(20),
                          width: context.r(20),
                          child: const CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Sign In'),
                ),
              ),

              SizedBox(height: context.r(16)),

              // Offline mode
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: auth.isLoading ? null : _offline,
                  icon: Icon(Icons.wifi_off_rounded, size: context.r(16)),
                  label: const Text('Use Offline (no sync)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.n500,
                    side: const BorderSide(color: AppColors.n200),
                  ),
                ),
              ),

              SizedBox(height: context.r(32)),

              // Server URL note
              Center(
                child: Text(
                  'Connects to your KukuTrack server',
                  style: TextStyle(fontSize: context.sp(10), color: AppColors.n400),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _Label(String text, BuildContext context) => Padding(
      padding: EdgeInsets.only(bottom: context.r(6)),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: context.sp(10),
          fontWeight: FontWeight.w700,
          color: AppColors.n500,
          letterSpacing: 0.5,
        ),
      ),
    );
