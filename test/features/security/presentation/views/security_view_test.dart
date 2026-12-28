import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/features/security/domain/models/biometric_availability.dart';
import 'package:app_flutter/features/security/presentation/viewmodels/security_view_model.dart';
import 'package:app_flutter/features/security/presentation/views/security_page.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_biometric_services.dart';
import '../../../../helpers/localized_app.dart';
import '../../../../helpers/static_security_view.dart';

void main() {
  testWidgets('renders every section in English', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(localizedApp(home: staticSecurityView()));
    await tester.pumpAndSettle();

    expect(find.text('Security & Sessions'), findsOneWidget);
    final passwordCard = find.byType(DsCard).first;
    expect(tester.getTopLeft(passwordCard).dx, 16);
    expect(tester.getTopRight(passwordCard).dx, 374);
    expect(
      tester.getTopLeft(find.byType(DsSectionHeader).first).dy -
          tester.getBottomLeft(find.byType(DsAppBar)).dy,
      20,
    );
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Current Password'), findsOneWidget);
    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Update Password'), findsOneWidget);
    expect(find.text('Biometric Authentication'), findsOneWidget);
    expect(find.text('Biometric Unlock'), findsOneWidget);
    expect(
      find.text(
        'Require fingerprint, face or other biometrics when opening the app',
      ),
      findsOneWidget,
    );
    expect(find.text('Active Sessions'), findsOneWidget);
    expect(
      find.text('Manage devices connected to your account.'),
      findsOneWidget,
    );
  });

  testWidgets('the password fields and the update button stay disabled', (
    tester,
  ) async {
    await tester.pumpWidget(localizedApp(home: staticSecurityView()));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNWidgets(2));
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.enabled, isFalse);
    }
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Update Password'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('renders in pt-PT', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: staticSecurityView(),
        locale: const Locale('pt', 'PT'),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in [
      'Segurança e sessões',
      'Alterar senha',
      'Senha atual',
      'Nova senha',
      'Atualizar senha',
      'Autenticação biométrica',
      'Desbloqueio biométrico',
      'Exija impressão digital, rosto ou outra biometria ao abrir o app',
      'Sessões ativas',
      'Gerencie os dispositivos conectados à sua conta.',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('the Apple platforms show the Face ID subtitle', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(localizedApp(home: staticSecurityView()));
    await tester.pumpAndSettle();

    expect(
      find.text('Require Face ID or Touch ID when opening the app'),
      findsOneWidget,
    );

    // The binding verifies the foundation variables before the test
    // package runs the registered tear-downs, so reset inline as well.
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('unavailable states disable the switch with guidance', (
    tester,
  ) async {
    const cases = {
      BiometricAvailability.noHardware:
          'This device does not support biometric unlock.',
      BiometricAvailability.notEnrolled:
          'Set up a biometric on this device to enable unlock.',
      BiometricAvailability.queryFailed:
          'Biometric availability could not be verified. Try again later.',
    };
    for (final entry in cases.entries) {
      // The view-model only enables the toggle with strict availability;
      // the static view receives the same combination.
      await tester.pumpWidget(
        localizedApp(
          home: staticSecurityView(availability: entry.key, canToggle: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.value), findsOneWidget, reason: entry.key.name);
      final control = tester.widget<DsSwitch>(find.byType(DsSwitch));
      expect(control.onChanged, isNull, reason: entry.key.name);
      expect(control.value, isFalse, reason: entry.key.name);
    }
  });

  testWidgets('the feedback renders as an error message', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: staticSecurityView(feedback: SecurityFeedback.cancelled),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Biometric confirmation was cancelled.'), findsOneWidget);
  });

  testWidgets('the loading state shows the progress indicator', (tester) async {
    await tester.pumpWidget(
      localizedApp(home: staticSecurityView(isLoading: true)),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the biometric row exposes one accessible toggle', (
    tester,
  ) async {
    final toggles = <bool>[];
    await tester.pumpWidget(
      localizedApp(
        home: staticSecurityView(onToggle: (enabled) => toggles.add(enabled)),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.bySemanticsLabel('Biometric Unlock');
    expect(toggle, findsOneWidget);
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Biometric Unlock',
        hint: 'Require fingerprint, face or other biometrics when opening the app',
        hasEnabledState: true,
        isEnabled: true,
        hasToggledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );

    await tester.tap(find.text('Biometric Unlock'));
    final row = tester.getRect(find.byType(DsSwitch));
    await tester.tapAt(Offset(row.right - 40, row.center.dy));
    await tester.pumpAndSettle();
    expect(toggles, [true, true]);

    await tester.pumpWidget(
      localizedApp(
        home: staticSecurityView(
          canToggle: false,
          availability: BiometricAvailability.notEnrolled,
          onToggle: toggles.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Biometric Unlock'));
    await tester.pumpAndSettle();
    expect(toggles, [true, true]);
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Biometric Unlock',
        hint: 'Set up a biometric on this device to enable unlock.',
        hasEnabledState: true,
        hasToggledState: true,
      ),
    );
  });

  testWidgets('fits compact screen, large text and dark theme', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 540),
            textScaler: TextScaler.linear(1.5),
          ),
          child: staticSecurityView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Security & Sessions'), findsOneWidget);
    expect(find.text('Biometric Unlock'), findsOneWidget);
    expect(find.text('Active Sessions'), findsOneWidget);
  });

  testWidgets('SecurityView matches heading hierarchy and lock icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: staticSecurityView(),
      ),
    );
    await tester.pumpAndSettle();

    final heading = tester.widget<Text>(find.text('Change Password'));
    expect(heading.style?.fontSize, 18);
    expect(heading.style?.fontWeight, FontWeight.w600);
    expect(find.byIcon(Icons.lock_outline), findsAtLeastNWidgets(1));
  });

  testWidgets(
    'SecurityPage refreshes availability on resume and forwards reason',
    (tester) async {
      final auth = FakeBiometricAuthRepository();
      final prefs = FakeBiometricUnlockPreferences();
      final model = SecurityViewModel(prefs, auth, 'user-fixture');

      await tester.pumpWidget(
        localizedApp(home: SecurityPage(createViewModel: () => model)),
      );
      await tester.pumpAndSettle();

      expect(model.canToggle, isTrue);

      auth.availabilityResult = BiometricAvailability.notEnrolled;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(model.availability, BiometricAvailability.notEnrolled);
      expect(model.canToggle, isFalse);

      auth.availabilityResult = BiometricAvailability.available;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DsSwitch));
      await tester.pumpAndSettle();

      expect(auth.reasons, [
        'Confirm your identity to change biometric unlock.',
      ]);
      expect(prefs.writes, ['user-fixture:true']);
    },
  );
}
