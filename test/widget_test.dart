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
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'helpers/auth_api.dart';
import 'helpers/memory_secure_storage.dart';

class Transport implements HttpTransport {
  Transport(this.absolute);
  final DateTime absolute;
  int avatarReads = 0;
  int menuReads = 0;
  int homeReads = 0;
  int? featureBadgeCount;
  final avatar = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGMwTTkOAAIyAWG0N8IAAAAAAElFTkSuQmCC',
  );
  @override
  Future<HttpResponse> send(HttpRequest r) async {
    final String body;
    if (r.path == '/profile/me/avatar') {
      avatarReads++;
      return HttpResponse(
        statusCode: 200,
        headers: const {
          'content-type': ['image/png'],
        },
        bodyBytes: avatar,
      );
    }
    if (r.path == '/profile/me') {
      body = jsonEncode({
        'id': userIdFixture,
        'name': 'Test User',
        'email': 'tester@example.org',
        'avatar': {
          'contentType': 'image/png',
          'sizeBytes': avatar.length,
          'width': 1,
          'height': 1,
          'updatedAt': '2026-12-21T22:00:00.123Z',
        },
      });
    } else if (r.path == '/app/home') {
      homeReads++;
      final badge = featureBadgeCount;
      body = jsonEncode({
        'generatedAt': '2026-12-27T21:00:00Z',
        'widgets': [
          {
            'featureId': 'tasks',
            'title': 'Tasks',
            'icon': 'tasks',
            'order': 1,
            'actionLabel': 'View all',
            'status': 'OK',
            'schemaVersion': badge == null ? null : 1,
            'summary': badge == null ? null : {'todayCount': badge},
            'badgeCount': badge,
          },
        ],
      });
    } else if (r.path == '/app/menu') {
      menuReads++;
      body = jsonEncode({
        'generatedAt': '2026-12-27T21:00:00Z',
        'groups': [
          {
            'id': 'daily',
            'title': 'Daily',
            'order': 1,
            'items': [
              {
                'featureId': 'tasks',
                'title': 'Tasks',
                'description': 'Daily tasks',
                'icon': 'tasks',
                'order': 1,
                'badgeCount': featureBadgeCount,
              },
            ],
          },
        ],
      });
    } else {
      body = identityBody(absolute: absolute);
    }
    return HttpResponse(
      statusCode: 200,
      headers: const {},
      bodyBytes: utf8.encode(body),
    );
  }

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
      final transport = Transport(absolute);
      if (mode != 'offline') {
        await c.unregister<HttpTransport>();
        c.registerSingleton<HttpTransport>(transport);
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
        await tester.pumpAndSettle();
        final avatar = tester.widget<DsAvatar>(find.byType(DsAvatar));
        expect(avatar.size, DsAvatarSize.sm);
        expect(avatar.imageBytes, orderedEquals(transport.avatar));
        expect(transport.avatarReads, 1);
        expect(find.text("Notes"), findsNothing);
        expect(find.text("View all"), findsNothing);
        await tester.tap(find.text("Menu"));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Tas');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tasks'));
        await tester.pumpAndSettle();
        expect(
          find.text('This feature is not available in the app yet.'),
          findsOneWidget,
        );
        await tester.tap(find.text("Home"));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Menu"));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Tas',
        );

        expect(transport.menuReads, 1);
        expect(transport.homeReads, 1);
        transport.featureBadgeCount = 3;
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pumpAndSettle();

        expect(transport.menuReads, 2);
        expect(transport.homeReads, 2);
        expect(find.text('3'), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Tas',
        );
        transport.featureBadgeCount = 5;
        // The short Menu must also refresh when the swipe starts below its rows.
        await tester.dragFrom(const Offset(400, 300), const Offset(0, 220));
        await tester.pumpAndSettle();
        expect(find.text('5'), findsOneWidget);
        expect(transport.menuReads, 3);
        expect(transport.homeReads, 2);

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);
        expect(transport.homeReads, 2);

        await tester.tap(find.text("Profile"));
        await tester.pumpAndSettle();
        for (final option in {
          "Dark": ThemeMode.dark,
          "Auto": ThemeMode.system,
          "Light": ThemeMode.light,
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
        find.text(mode == 'valid' ? 'Hello, Test User' : "Sign In"),
        findsOneWidget,
      );
      app.session?.dispose();
    });
  }
}
