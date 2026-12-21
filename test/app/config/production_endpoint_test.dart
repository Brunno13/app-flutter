import 'dart:io';

import 'package:app_flutter/app/bootstrap/bootstrap.dart';
import 'package:app_flutter/app/config/app_config.dart';
import 'package:app_flutter/app/di/dependency_injection.dart';
import 'package:app_flutter/app/environment/app_environment.dart';
import 'package:app_flutter/features/auth/auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('only production bundles the optional local endpoint', () async {
    const path = 'assets/production/api-base-url.txt';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      manifest.listAssets().contains(path),
      appFlavor == 'production' && File(path).existsSync(),
    );
    expect(await localProductionEndpoint(AppEnvironment.staging), isNull);
  });

  test('build definitions override local production configuration', () async {
    const environment = AppEnvironment.production;
    const defined = bool.hasEnvironment('API_BASE_URL');
    final file = File('assets/production/api-base-url.txt');
    final useFile = !defined && appFlavor == 'production' && file.existsSync();
    final expected = useFile
        ? AppConfig(
            environment: environment,
            apiBaseUrl: file.readAsStringSync(),
          )
        : AppConfig.fromDefines(environment);
    final local = await localProductionEndpoint(environment);
    if (!useFile) expect(local, isNull);

    final container = GetIt.asNewInstance();
    addTearDown(container.reset);
    await configureDependencies(
      container,
      environment: environment,
      apiBaseUrl: local,
    );
    expect(container<AppConfig>().apiBaseUrl == expected.apiBaseUrl, isTrue);
    expect(
      container.isRegistered<AuthRepository>(),
      expected.apiBaseUrl != null,
    );
  });
}
