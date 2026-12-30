import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/app_shell.dart';
import '../widgets/cricket_animations.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.redirectTo,
    this.reasonMessage,
  });

  final String? redirectTo;
  final String? reasonMessage;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePass = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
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

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);

    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;

    if (_isSignUp) {
      if (pass != _confirmCtrl.text) {
        setState(() => _error = 'Passwords do not match.');
        return;
      }
      setState(() => _busy = true);
      final err = await ref.read(authProvider.notifier).signUpWithEmail(
            name: _nameCtrl.text,
            email: email,
            password: pass,
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err;
      });
      if (err == null) {
        final name = ref.read(authProvider).displayName;
        await ref
            .read(userProfileProvider.notifier)
            .updateProfile(displayName: name);
        if (!mounted) return;
        _showWelcome(context, name);
        final target = widget.redirectTo;
        if (target == null || target.isEmpty) {
          context.go('/');
        }
      }
    } else {
      setState(() => _busy = true);
      final err =
          await ref.read(authProvider.notifier).signInWithEmail(email, pass);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err;
      });
      if (err == null) {
        final name = ref.read(authProvider).displayName;
        await ref
            .read(userProfileProvider.notifier)
            .updateProfile(displayName: name);
        if (!mounted) return;
        _showWelcome(context, name);
        final target = widget.redirectTo;
        if (target == null || target.isEmpty) {
          context.go('/');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return AppShell(
      title: _isSignUp ? 'Create Account' : 'Sign In Required',
      showBack: true,
      maxWidth: 520,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Branded Header
          Center(
            child: Column(
              children: [
                const AnimatedCricketEmblem(size: 56),
                const SizedBox(height: 10),
                const Text(
                  'CricPulse Account',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: CricColors.primaryInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConfig.isSupabaseActive
                      ? 'Secured by Supabase Email & Password'
                      : 'Email & Password login required (saved on this device)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: CricColors.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Compulsory login reason banner when redirected from Match / Tournament / Score
          if (widget.reasonMessage != null &&
              widget.reasonMessage!.isNotEmpty &&
              auth.requiresLogin) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFDBA74)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded,
                      color: CricColors.blazeOrange, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.reasonMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC2410C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Already signed in view
          if (!auth.requiresLogin)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            color: CricColors.subtlePositive, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Welcome to CricPulse, ${auth.displayName}!',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: CricColors.primaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Signed in as ${auth.email ?? auth.displayName}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: CricColors.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.home_rounded, size: 16),
                            label: const Text('Go Home'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await ref.read(authProvider.notifier).signOut();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Signed out safely.')),
                                );
                              }
                            },
                            icon: const Icon(Icons.logout_rounded, size: 16),
                            label: const Text('Sign Out'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // Sign In / Create Account Card (NO Guest bypass!)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Sign In')),
                            selected: !_isSignUp,
                            onSelected: (_) => setState(() {
                              _isSignUp = false;
                              _error = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Create Account')),
                            selected: _isSignUp,
                            onSelected: (_) => setState(() {
                              _isSignUp = true;
                              _error = null;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isSignUp) ...[
                      TextField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Full Name *',
                          hintText: 'e.g. Sai Krishna',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email Address *',
                        hintText: 'you@example.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePass,
                      decoration: InputDecoration(
                        labelText: 'Password *',
                        hintText: 'Minimum 6 characters',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePass
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () =>
                              setState(() => _obscurePass = !_obscurePass),
                        ),
                      ),
                    ),
                    if (_isSignUp) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmCtrl,
                        obscureText: _obscurePass,
                        decoration: const InputDecoration(
                          labelText: 'Confirm Password *',
                          prefixIcon: Icon(Icons.lock_reset_rounded),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: CricColors.wicketRed.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: CricColors.wicketRed.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: CricColors.wicketRed,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _submit,
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(_isSignUp
                                ? Icons.person_add_alt_1_rounded
                                : Icons.login_rounded),
                        label: Text(
                          _busy
                              ? 'Please wait...'
                              : (_isSignUp
                                  ? 'Create Account & Login'
                                  : 'Sign In'),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Note: Mobile OTP login requires a paid SMS service, so CricPulse uses Email & Password login for free, secure access. Viewing live public scorecards stays open for everyone.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: CricColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
