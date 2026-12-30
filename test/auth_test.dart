import 'package:cricpulse/presentation/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('auth starts logged out and requires login', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final initial = container.read(authProvider);
    expect(initial.isAuthenticated, isFalse);
    expect(initial.requiresLogin, isTrue);
  });

  test('signUp, wrong password rejection, signIn, and signOut work cleanly', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);

    // Invalid email / short password rejected
    expect(
      await notifier.signUpWithEmail(
        name: 'Sai Krishna',
        email: 'bad-email',
        password: '123',
      ),
      isNotNull,
    );

    // Valid sign up succeeds & logs in
    expect(
      await notifier.signUpWithEmail(
        name: 'Sai Krishna',
        email: 'sai@example.com',
        password: 'secret123',
      ),
      isNull,
    );
    expect(container.read(authProvider).requiresLogin, isFalse);
    expect(container.read(authProvider).displayName, 'Sai Krishna');

    // Duplicate sign up rejected
    expect(
      await notifier.signUpWithEmail(
        name: 'Other',
        email: 'sai@example.com',
        password: 'secret123',
      ),
      isNotNull,
    );

    // Sign out locks again
    await notifier.signOut();
    expect(container.read(authProvider).requiresLogin, isTrue);

    // Wrong password rejected
    expect(
      await notifier.signInWithEmail('sai@example.com', 'wrongpass'),
      isNotNull,
    );
    expect(container.read(authProvider).requiresLogin, isTrue);

    // Right password succeeds
    expect(
      await notifier.signInWithEmail('sai@example.com', 'secret123'),
      isNull,
    );
    expect(container.read(authProvider).requiresLogin, isFalse);
  });
}
