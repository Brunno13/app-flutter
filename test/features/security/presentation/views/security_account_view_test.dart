import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';
import 'package:app_flutter/features/security/domain/repositories/security_account_repository.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/features/security/presentation/views/security_page.dart';
import 'package:app_flutter/features/security/presentation/views/security_view.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/app_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_biometric_services.dart';
import '../../../../helpers/localized_app.dart';

class _FakeAccountRepo implements SecurityAccountRepository {
  List<ActiveSession> sessions = [
    ActiveSession(
      id: '11111111-1111-4111-8111-111111111111',
      current: true,
      userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/27.2 Safari/605.1.15',
      ipAddress: '192.168.31.169',
      createdAt: DateTime.utc(2026, 12, 20),
      lastUsedAt: DateTime.utc(2026, 12, 23),
      expiresAt: DateTime.utc(2027, 1, 20),
    ),
    ActiveSession(
      id: '22222222-2222-4222-8222-222222222222',
      current: false,
      userAgent: null,
      ipAddress: '192.168.31.58',
      createdAt: DateTime.utc(2026, 12, 20),
      lastUsedAt: DateTime.utc(2026, 12, 21),
      expiresAt: DateTime.utc(2027, 1, 20),
    ),
  ];
  int passwordChanges = 0;

  @override
  Future<List<ActiveSession>> listSessions() async => sessions;

  @override
  Future<void> revokeSession(String sessionId) async {
    sessions = sessions.where((s) => s.id != sessionId).toList();
  }

  @override
  Future<void> revokeOtherSessions() async {
    sessions = sessions.where((s) => s.current).toList();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    passwordChanges++;
    sessions = sessions.where((s) => s.current).toList();
  }
}

void main() {
  testWidgets(
    'long userAgent never overlaps the delete button on narrow screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _FakeAccountRepo();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.5),
            ),
            child: SecurityView(
              isLoading: false,
              availability: null,
              switchIsOn: false,
              canToggle: false,
              feedback: null,
              onToggle: (_) {},
              hasAccountActions: true,
              currentPasswordController: TextEditingController(),
              newPasswordController: TextEditingController(),
              sessions: repo.sessions,
              onRevokeSession: (_) {},
              onRevokeOtherSessions: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Current session'), findsOneWidget);
      expect(find.text('Unknown device'), findsOneWidget);
      expect(find.textContaining('192.168.31.169'), findsOneWidget);
      expect(find.text('Revoke all other sessions'), findsOneWidget);

      final userAgentBox = tester.getRect(find.textContaining('Mozilla/5.0'));
      final deleteButtonBox = tester.getRect(find.byType(IconButton).at(2));
      expect(userAgentBox.right, lessThanOrEqualTo(deleteButtonBox.left));
    },
  );

  testWidgets('password change confirms via AppDialog and shows success', (
    tester,
  ) async {
    final bio = FakeBiometricAuthRepository();
    final prefs = FakeBiometricUnlockPreferences();
    final account = _FakeAccountRepo();
    final model = SecurityViewModel(
      prefs,
      bio,
      'user-1',
      accountRepository: account,
    );

    await tester.pumpWidget(
      localizedApp(home: SecurityPage(createViewModel: () => model)),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'current-password-123');
    await tester.enterText(fields.at(1), 'new-strong-password-456');
    await tester.pumpAndSettle();

    // Toggle visibility icon on current password field.
    expect(tester.widget<TextField>(fields.at(0)).obscureText, isTrue);
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.at(0)).obscureText, isFalse);

    await tester.ensureVisible(find.text('Update Password'));
    await tester.tap(find.text('Update Password'));
    await tester.pumpAndSettle();

    expect(find.byType(AppDialog), findsOneWidget);
    expect(find.text('Update password?'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(account.passwordChanges, 1);
    expect(find.text('Password updated'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);
    expect(find.text('Revoke all other sessions'), findsNothing);
  });

  testWidgets('revoking all other sessions confirms and shows success', (
    tester,
  ) async {
    final bio = FakeBiometricAuthRepository();
    final prefs = FakeBiometricUnlockPreferences();
    final account = _FakeAccountRepo();
    final model = SecurityViewModel(
      prefs,
      bio,
      'user-1',
      accountRepository: account,
    );

    await tester.pumpWidget(
      localizedApp(
        locale: const Locale('pt', 'BR'),
        home: SecurityPage(createViewModel: () => model),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.text('Revogar todas as outras sessões');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Revogar outras sessões?'), findsOneWidget);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(find.text('Sessões revogadas'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Revogar todas as outras sessões'), findsNothing);
    expect(find.text('Nenhuma outra sessão ativa.'), findsOneWidget);
  });

  testWidgets(
    'password policy hint turns red/green live and gates Update Password button',
    (tester) async {
      final bio = FakeBiometricAuthRepository();
      final prefs = FakeBiometricUnlockPreferences();
      final account = _FakeAccountRepo();
      final model = SecurityViewModel(
        prefs,
        bio,
        'user-1',
        accountRepository: account,
      );

      await tester.pumpWidget(
        localizedApp(home: SecurityPage(createViewModel: () => model)),
      );
      await tester.pumpAndSettle();

      const hintText =
          'Use 15 or more characters (up to 72 UTF-8 bytes), different from your current password.';
      Color? hintColor() =>
          tester.widget<Text>(find.text(hintText)).style?.color;
      FilledButton submitButton() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Update Password'),
      );

      final colors = Theme.of(tester.element(find.text(hintText))).colorScheme;

      // Both empty: neutral muted color and disabled button.
      expect(hintColor(), colors.onSurfaceVariant);
      expect(submitButton().onPressed, isNull);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'current-password-123');
      await tester.enterText(fields.at(1), 'short');
      await tester.pumpAndSettle();

      // Invalid password: red hint, disabled button, no redundant error text.
      expect(hintColor(), colors.error);
      expect(submitButton().onPressed, isNull);
      expect(
        find.text('The new password must have at least 15 characters.'),
        findsNothing,
      );
      expect(find.byType(AppDialog), findsNothing);
      expect(account.passwordChanges, 0);

      // Same as current password: still red and disabled.
      await tester.enterText(fields.at(1), 'current-password-123');
      await tester.pumpAndSettle();
      expect(hintColor(), colors.error);
      expect(submitButton().onPressed, isNull);

      // Valid password: green hint and enabled button.
      await tester.enterText(fields.at(1), 'new-strong-password-456');
      await tester.pumpAndSettle();
      expect(hintColor(), colors.tertiary);
      expect(submitButton().onPressed, isNotNull);

      // Clearing both returns to neutral color and disabled button.
      await tester.enterText(fields.at(0), '');
      await tester.enterText(fields.at(1), '');
      await tester.pumpAndSettle();
      expect(hintColor(), colors.onSurfaceVariant);
      expect(submitButton().onPressed, isNull);
    },
  );

  testWidgets(
    'revoking single other session shows success; revoking current invokes callback',
    (tester) async {
      final bio = FakeBiometricAuthRepository();
      final prefs = FakeBiometricUnlockPreferences();
      final account = _FakeAccountRepo();
      var revokedCurrent = 0;
      final model = SecurityViewModel(
        prefs,
        bio,
        'user-1',
        accountRepository: account,
      );

      await tester.pumpWidget(
        localizedApp(
          home: SecurityPage(
            createViewModel: () => model,
            onSessionRevoked: () async => revokedCurrent++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Revoke the second (non-current) session.
      final otherDelete = find.byTooltip('Revoke session').at(1);
      await tester.ensureVisible(otherDelete);
      await tester.tap(otherDelete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Session revoked'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(revokedCurrent, 0);
      expect(find.text('No other active sessions.'), findsOneWidget);

      // Revoke the remaining (current) session.
      final currentDelete = find.byTooltip('Revoke session').first;
      await tester.ensureVisible(currentDelete);
      await tester.tap(currentDelete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(revokedCurrent, 1);
      expect(find.text('Session revoked'), findsNothing);
    },
  );

  testWidgets('renders smartphone icon for friendly mobile User-Agent values', (
    tester,
  ) async {
    final sessions = [
      ActiveSession(
        id: '11111111-1111-4111-8111-111111111111',
        current: true,
        userAgent: 'iPhone de Brunno (iOS 27.2)',
        ipAddress: '192.168.31.169',
        createdAt: DateTime.utc(2026, 12, 20),
        lastUsedAt: DateTime.utc(2026, 12, 24),
        expiresAt: DateTime.utc(2027, 1, 20),
      ),
      ActiveSession(
        id: '22222222-2222-4222-8222-222222222222',
        current: false,
        userAgent: 'Pixel 9 (Android 15)',
        ipAddress: '192.168.31.58',
        createdAt: DateTime.utc(2026, 12, 20),
        lastUsedAt: DateTime.utc(2026, 12, 23),
        expiresAt: DateTime.utc(2027, 1, 20),
      ),
      ActiveSession(
        id: '33333333-3333-4333-8333-333333333333',
        current: false,
        userAgent: 'bruno-runtime/4.4.0',
        ipAddress: '192.168.31.169',
        createdAt: DateTime.utc(2026, 12, 20),
        lastUsedAt: DateTime.utc(2026, 12, 22),
        expiresAt: DateTime.utc(2027, 1, 20),
      ),
    ];

    await tester.pumpWidget(
      localizedApp(
        home: SecurityView(
          isLoading: false,
          availability: null,
          switchIsOn: false,
          canToggle: false,
          feedback: null,
          onToggle: (_) {},
          hasAccountActions: true,
          currentPasswordController: TextEditingController(),
          newPasswordController: TextEditingController(),
          sessions: sessions,
          onRevokeSession: (_) {},
          onRevokeOtherSessions: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.smartphone), findsNWidgets(2));
    expect(find.byIcon(Icons.computer), findsOneWidget);
  });
}
