import 'dart:io';

import 'package:app_flutter/features/sync/data/persistence/sync_state_store.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/load_objectbox_library.dart';

void main() {
  late Directory tempDir;
  late Store store;

  setUpAll(loadObjectBoxLibraryForTests);

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('sync-state-store-');
    store = Store(getObjectBoxModel(), directory: tempDir.path);
  });

  tearDown(() {
    store.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test(
    'persists, replaces, watches and isolates timestamps by scope and account',
    () async {
      final staging = SyncStateStore(
        store,
        environment: 'staging',
        baseUrl: Uri.parse('https://staging.example.org/'),
      );
      final prod = SyncStateStore(
        store,
        environment: 'production',
        baseUrl: Uri.parse('https://api.example.org'),
      );

      final emissions = <Map<String, DateTime>>[];
      final sub = staging.watchForUser('user-a').listen(emissions.add);
      addTearDown(sub.cancel);

      final firstTime = DateTime.utc(2026, 12, 30, 12, 40);
      final secondTime = DateTime.utc(2026, 12, 30, 13, 05);

      staging.saveLastSyncedAt('user-a', 'app_config', firstTime);
      await pumpEventQueue();
      expect(staging.loadLastSyncedAt('user-a', 'app_config'), firstTime);
      expect(staging.loadLastSyncedAt('user-b', 'app_config'), isNull);
      expect(prod.loadLastSyncedAt('user-a', 'app_config'), isNull);

      staging.saveLastSyncedAt('user-a', 'app_config', secondTime);
      staging.saveLastSyncedAt('user-a', 'tasks', firstTime);
      await pumpEventQueue();
      expect(staging.loadAllForUser('user-a'), {
        'app_config': secondTime,
        'tasks': firstTime,
      });
      expect(emissions.last['app_config'], secondTime);

      prod.saveLastSyncedAt('user-a', 'app_config', firstTime);
      staging.clearForUser('user-a');
      expect(staging.loadAllForUser('user-a'), isEmpty);
      expect(prod.loadLastSyncedAt('user-a', 'app_config'), firstTime);

      staging.saveLastSyncedAt('user-b', 'tasks', firstTime);
      staging.clear();
      expect(staging.loadAllForUser('user-b'), isEmpty);
      expect(prod.loadLastSyncedAt('user-a', 'app_config'), firstTime);
    },
  );
}
