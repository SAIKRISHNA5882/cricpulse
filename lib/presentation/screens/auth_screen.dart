import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/app_shell.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _nameCtrl = TextEditingController(text: 'Official Scorer');
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showWelcome(BuildContext context, String name) {
    final clean = name.trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: CricColors.primaryInk,
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF4ADE80), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                clean.isNotEmpty
                    ? 'Successfully logged in! Welcome to CricPulse, $clean!'
                    : 'Successfully logged in! Welcome to CricPulse!',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return AppShell(
      title: 'Sign In',
      showBack: true,
      maxWidth: 560,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Clear welcome / active session banner
          Card(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFFEFF6FF), Color(0xFFFFFFFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user_rounded,
                          color: CricColors.royalBlue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Welcome to CricPulse, ${auth.displayName}!',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                            color: CricColors.primaryInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppConfig.isSupabaseActive
                        ? 'Cloud sync active · Signed in as ${auth.isGuest ? 'Guest Scorer' : 'Member'}'
                        : 'Offline local mode ready · Scores save right on your device.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: CricColors.secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick Guest Scorer Login',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Enter your name to start scoring offline right away. Your name also shows up on your Profile and Umpire sign-off.',
                    style: TextStyle(fontSize: 13, color: CricColors.secondaryInk),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Your Name',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final name = _nameCtrl.text.trim().isEmpty
                            ? 'Official Scorer'
                            : _nameCtrl.text.trim();
                        await ref.read(authProvider.notifier).signInGuest(name);
                        await ref
                            .read(userProfileProvider.notifier)
                            .updateProfile(displayName: name);
                        if (context.mounted) {
                          _showWelcome(context, name);
                          context.go('/');
                        }
                      },
                      icon: const Icon(Icons.sports_cricket_rounded),
                      label: const Text('Continue to CricPulse'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Email Sign-In (Online Sync)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: CricColors.wicketRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (_emailCtrl.text.trim().isEmpty) {
                                setState(
                                    () => _error = 'Enter your email address.');
                                return;
                              }
                              setState(() {
                                _busy = true;
                                _error = null;
                              });
                              final err = await ref
                                  .read(authProvider.notifier)
                                  .signInWithEmail(
                                    _emailCtrl.text.trim(),
                                    _passwordCtrl.text,
                                  );
                              if (!mounted) return;
                              setState(() {
                                _busy = false;
                                _error = err;
                              });
                              if (err == null && context.mounted) {
                                final signedInName =
                                    ref.read(authProvider).displayName;
                                _showWelcome(context, signedInName);
                                context.go('/');
                              }
                            },
                      icon: const Icon(Icons.login_rounded),
                      label: Text(_busy ? 'Signing in...' : 'Sign In'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
