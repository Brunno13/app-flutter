import 'package:app_flutter/app/app.dart';
import 'package:app_flutter/app/navigation/route_error_view.dart';
import 'package:app_flutter/app/navigation/session_controller.dart';
import 'package:app_flutter/app/theme/domain/theme_preferences.dart';
import 'package:app_flutter/app/theme/theme_view_model.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/features/note/note.dart';
import 'package:app_flutter/features/profile/profile.dart';
import 'package:app_flutter/l10n/app_localizations.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_avatar_services.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_notes_repository.dart';
import '../helpers/localized_app.dart';
import '../helpers/static_edit_profile_view.dart';
import '../helpers/static_profile_view.dart';

Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository repo, {
  ThemeViewModel? theme,
}) async {
  final controller = SessionController(repo);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    App(
      themeViewModel: theme ?? ThemeViewModel(),
      session: controller,
      createAuthViewModel: () => AuthViewModel(repo),
      createProfileViewModel: createFakeProfileViewModel,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> signInEnglish(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
  await tester.enterText(find.byType(TextField).at(1), 'fixture-password');
  await tester.pumpAndSettle();
  final submit = find.widgetWithText(ElevatedButton, 'Sign In');
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

class _FailingPreferences extends Fake implements ThemePreferences {
  @override
  void write(String userId, ThemeChoice choice) =>
      throw StateError('write failed');
}

void main() {
  testWidgets(
    'an earlier regional match outranks a later exact language and preserves input',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      dispatcher.localesTestValue = const [
        Locale('es', 'ES'),
        Locale('pt', 'BR'),
        Locale('en'),
      ];
      await pumpApp(tester, FakeAuthRepository());
      expect(find.text('Entrar'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'tester@example.org',
      );
      await tester.enterText(find.byType(TextField).last, 'fixture-password');
      dispatcher.localesTestValue = const [
        Locale('es', 'ES'),
        Locale('en', 'US'),
        Locale('pt'),
      ];
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsOneWidget);
      expect(
        tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((field) => field.controller.text),
        ['tester@example.org', 'fixture-password'],
      );
    },
  );

  for (final (language, title) in [
    ('pt', 'Nota 1.000'),
    ('en', 'Note 1,000'),
  ]) {
    testWidgets('new note uses the active $language number format', (
      tester,
    ) async {
      String? added;
      final note = Note(
        id: 1,
        title: 'Original',
        body: '',
        updatedAt: DateTime.utc(2026),
      );
      await tester.pumpWidget(
        localizedApp(
          locale: Locale(language),
          home: NotesView(
            notes: List.filled(999, note),
            onAddNote: (value) => added = value,
            onDeleteNote: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      expect(added, title);
    });
  }

  testWidgets(
    'compact Profile localizes theme and logout warnings with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(dispatcher.clearLocalesTestValue);
      dispatcher.localesTestValue = const [Locale('en')];
      final repo = FakeAuthRepository()
        ..logoutOutcome = const LogoutOutcome(
          Revocation.unconfirmed,
          LocalCleanup.cleared,
        );
      await pumpApp(tester, repo, theme: ThemeViewModel(_FailingPreferences()));
      await tester.ensureVisible(find.text('Sign In'));
      await signInEnglish(tester);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Foto do perfil'), findsOneWidget);
      await tester.ensureVisible(find.text('Escuro'));
      await tester.tap(find.text('Escuro'));
      await tester.pumpAndSettle();
      expect(
        find.text('O tema foi alterado, mas não pôde ser salvo.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sair'));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      final confirmSignOut = find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Sair'),
      );
      await tester.ensureVisible(confirmSignOut);
      await tester.pumpAndSettle();
      await tester.tap(confirmSignOut);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Saída local concluída; a revogação no servidor não foi confirmada.',
        ),
        findsOneWidget,
      );
    },
  );

  test('supported locales are language-only en and pt', () {
    expect(AppLocalizations.supportedLocales, [Locale('en'), Locale('pt')]);
    expect(lookupAppLocalizations(const Locale('pt', 'PT')).localeName, 'pt');
    expect(lookupAppLocalizations(const Locale('en', 'US')).localeName, 'en');
    // Unsupported locales are rejected by the delegate; the framework
    // then falls back to the first supported locale (English).
    expect(
      AppLocalizations.delegate.isSupported(const Locale('fr', 'FR')),
      isFalse,
    );
  });

  testWidgets('login renders in pt-BR with localized failure guidance', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..nextFailure = const InvalidCredentialsFailure();
    final model = AuthViewModel(repository);
    addTearDown(model.dispose);
    await tester.pumpWidget(
      localizedApp(
        home: LoginPage(createViewModel: () => model),
        locale: const Locale('pt', 'BR'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('Seu e-mail'), findsOneWidget);
    expect(find.text('Sua senha'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Entrar'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'tester@example.org');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
  });

  for (final (language, seconds, expected) in <(String, int?, String)>[
    ('pt', null, 'Muitas tentativas. Tente novamente mais tarde.'),
    ('pt', 0, 'Muitas tentativas. Tente novamente agora.'),
    ('pt', 1, 'Muitas tentativas. Tente novamente em 1 segundo.'),
    ('pt', 2, 'Muitas tentativas. Tente novamente em 2 segundos.'),
    ('en', null, 'Too many attempts. Try again later.'),
    ('en', 0, 'Too many attempts. Try again now.'),
    ('en', 1, 'Too many attempts. Try again in 1 second.'),
    ('en', 2, 'Too many attempts. Try again in 2 seconds.'),
  ]) {
    testWidgets('rate limit in $language with retry-after $seconds', (
      tester,
    ) async {
      final repository = FakeAuthRepository()
        ..nextFailure = RateLimitedFailure(
          seconds == null ? null : Duration(seconds: seconds),
        );
      final model = AuthViewModel(repository);
      addTearDown(model.dispose);
      await tester.pumpWidget(
        localizedApp(
          home: LoginPage(createViewModel: () => model),
          locale: Locale(language),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'tester@example.org',
      );
      await tester.enterText(find.byType(TextField).last, 'fixture-password');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed !=
            null,
        (seconds ?? 0) == 0,
      );
    });
  }

  testWidgets('home greeting preserves the user name in both languages', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        home: const HomeView(userName: 'Test User'),
        locale: const Locale('pt', 'PT'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Olá, Test User'), findsOneWidget);

    await tester.pumpWidget(
      localizedApp(
        home: const HomeView(userName: 'Test User'),
        locale: const Locale('en', 'US'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello, Test User'), findsOneWidget);
  });

  testWidgets('profile renders in pt-PT including disabled options', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        home: Scaffold(body: staticProfileView()),
        locale: const Locale('pt', 'PT'),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in [
      'Editar dados do perfil',
      'Sincronização',
      'Segurança e sessões',
      'Tema do app',
      'Escolha a aparência do aplicativo',
      'Claro',
      'Escuro',
      'Auto',
      'Sair',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('edit profile renders in pt-PT', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: staticEditProfileView(),
        locale: const Locale('pt', 'PT'),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in [
      'Editar dados do perfil',
      'Foto de perfil',
      'Alterar foto',
      'Dados pessoais',
      'Nome',
      'Salvar nome',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('notes empty state and title render in Portuguese', (
    tester,
  ) async {
    final repository = FakeNotesRepository();
    await tester.pumpWidget(
      localizedApp(
        home: NotesPage(createViewModel: () => NotesViewModel(repository)),
        locale: const Locale('pt', 'BR'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Notas'), findsOneWidget);
    expect(find.text('Nenhuma nota ainda'), findsOneWidget);
  });

  testWidgets('unknown route renders in Portuguese', (tester) async {
    await tester.pumpWidget(
      localizedApp(
        home: const RouteErrorView(homePath: '/'),
        locale: const Locale('pt', 'BR'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Página não encontrada'), findsOneWidget);
    expect(find.text('Ir para a página inicial'), findsOneWidget);
  });

  testWidgets(
    'device preference order picks the first supported locale, then falls back to English',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      final repo = FakeAuthRepository();
      dispatcher.localesTestValue = const [
        Locale('es', 'ES'),
        Locale('pt', 'BR'),
      ];
      await pumpApp(tester, repo);
      expect(find.widgetWithText(ElevatedButton, 'Entrar'), findsOneWidget);
      expect(find.text('Seu e-mail'), findsOneWidget);

      dispatcher.localesTestValue = const [Locale('fr', 'FR')];
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
      expect(find.text('Your email'), findsOneWidget);
    },
  );

  testWidgets(
    'switching the device locale in Profile preserves tab, theme and session',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      final repo = FakeAuthRepository();
      final theme = ThemeViewModel();
      dispatcher.localesTestValue = const [Locale('en', 'US')];
      await pumpApp(tester, repo, theme: theme);
      await signInEnglish(tester);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(theme.themeMode, ThemeMode.dark);
      expect(find.byType(LoginView), findsNothing);

      dispatcher.localesTestValue = const [Locale('pt', 'BR')];
      await tester.pumpAndSettle();

      expect(find.byType(LoginView), findsNothing);
      expect(theme.themeMode, ThemeMode.dark);
      final bar = tester.widget<DsBottomNavigation>(
        find.byType(DsBottomNavigation),
      );
      expect(bar.selectedIndex, 2);
      expect(find.text('Tema do app'), findsOneWidget);
      expect(find.text('Escuro'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(ProfileView))).brightness,
        Brightness.dark,
      );
      // End the session so the controller's expiry timer does not leak.
      await tester.ensureVisible(find.text('Sair'));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      final confirmSignOut = find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Sair'),
      );
      await tester.ensureVisible(confirmSignOut);
      await tester.pumpAndSettle();
      await tester.tap(confirmSignOut);
      await tester.pumpAndSettle();
      expect(find.byType(LoginView), findsOneWidget);
    },
  );
}
