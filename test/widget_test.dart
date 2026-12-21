import 'dart:convert';

import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:app_flutter/features/auth/data/persistence/auth_session_record_store.dart';
import 'package:app_flutter/features/home/home.dart';
import 'package:app_flutter/shared/domain/network/http_request.dart';
import 'package:app_flutter/shared/domain/network/http_response.dart';
import 'package:app_flutter/shared/domain/network/http_transport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'helpers/auth_api.dart';
import 'helpers/memory_secure_storage.dart';

class Transport implements HttpTransport {
  Transport(this.absolute);
  final DateTime absolute;
  @override
  Future<HttpResponse> send(HttpRequest r) async => HttpResponse(
    statusCode: 200,
    headers: {},
    bodyBytes: utf8.encode(identityBody(absolute: absolute)),
  );
  @override
  void dispose() {}
}

void main() {
  for (final mode in ['offline', 'empty', 'valid']) {
    testWidgets('startup $mode', (tester) async {
      final c = GetIt.asNewInstance();
      final now = DateTime.now().toUtc(),
          absolute = now.add(Duration(days: 30));
      final storage = MemorySecureStorage();
      final uri = Uri.parse('https://api.example.org');
      final records = AuthSessionRecordStore(
        storage,
        environment: 'production',
        baseUrl: uri,
      );
      if (mode == 'valid') {
        await records.save(
          seededRecord(
            accessIssuedAt: now.subtract(Duration(minutes: 2)),
            accessExpiresAt: now.add(Duration(minutes: 4)),
            refreshExpiresAt: now.add(Duration(days: 6)),
            sessionExpiresAt: absolute,
          ),
        );
      }
      await configureDependencies(
        c,
        environment: AppEnvironment.production,
        apiBaseUrl: mode == 'offline' ? '' : uri.toString(),
        secureStorage: storage,
      );
      if (mode != 'offline') {
        await c.unregister<HttpTransport>();
        c.registerSingleton<HttpTransport>(Transport(absolute));
      }
      final app = await prepareApp(c);
      addTearDown(() async {
        await c.reset();
      });
      await tester.pumpWidget(app);
      expect(
        find.byType(HomeView),
        mode == "valid" ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(LoginView),
        mode == "valid" ? findsNothing : findsOneWidget,
      );
      if (mode != "valid") {
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          mode == "offline" ? isNull : isNotNull,
        );
      } else {
        expect(find.text("Notes"), findsNothing);
        await tester.tap(find.text("Profile"));
        await tester.pumpAndSettle();
        for (final option in {
          "DARK": ThemeMode.dark,
          "AUTO": ThemeMode.system,
          "LIGHT": ThemeMode.light,
        }.entries) {
          await tester.ensureVisible(find.text(option.key));
          await tester.tap(find.text(option.key));
          await tester.pumpAndSettle();
          expect(
            tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
            option.value,
          );
        }
        await tester.tap(find.text("Home"));
      }
      await tester.pumpAndSettle();
      expect(
        find.text(mode == 'valid' ? 'Welcome, Test User!' : "Sign In"),
        findsOneWidget,
      );
      app.session?.dispose();
    });
  }
}
