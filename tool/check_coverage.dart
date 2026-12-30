import 'dart:io';

bool generated(String path) =>
    path.startsWith('lib/l10n/app_localizations') ||
    ['.g.dart', '.config.dart', '.freezed.dart'].any(path.endsWith);

// Current application behavior. Revisit this list when feature logic lands.
const behavior = {
  'lib/app/account/account_display_name.dart',
  'lib/app/config/app_config.dart',
  'lib/app/environment/app_environment.dart',
  'lib/app/localization/app_locale.dart',
  'lib/app/navigation/app_router.dart',
  'lib/app/navigation/session_controller.dart',
  'lib/app/sync/catalog_refresh_coordinator.dart',
  'lib/app/theme/app_theme.dart',
  'lib/app/theme/data/objectbox_theme_preferences.dart',
  'lib/app/theme/theme_view_model.dart',
  'lib/features/auth/data/mappers/auth_user_parser.dart',
  'lib/features/auth/data/mappers/login_response_mapper.dart',
  'lib/features/auth/data/mappers/session_identity_mapper.dart',
  'lib/features/auth/data/mappers/textual_uuid.dart',
  'lib/features/auth/data/mappers/utc_instant_parser.dart',
  'lib/features/auth/data/persistence/auth_session_record.dart',
  'lib/features/auth/data/persistence/auth_session_record_store.dart',
  'lib/features/auth/data/persistence/login_profile_cache.dart',
  'lib/features/auth/data/repositories/quarkus_auth_repository.dart',
  'lib/features/auth/domain/errors/auth_failure.dart',
  'lib/features/auth/domain/models/auth_session.dart',
  'lib/features/auth/domain/models/auth_user.dart',
  'lib/features/auth/presentation/viewmodels/auth_view_model.dart',
  'lib/features/home/data/mappers/home_response_mapper.dart',
  'lib/features/home/data/persistence/home_feed_cache.dart',
  'lib/features/home/data/repositories/quarkus_home_repository.dart',
  'lib/features/home/domain/models/home_feed.dart',
  'lib/features/home/presentation/viewmodels/home_view_model.dart',
  'lib/features/home/presentation/widgets/home_widget_registry.dart',
  'lib/features/menu/data/mappers/menu_response_mapper.dart',
  'lib/features/menu/data/persistence/menu_cache.dart',
  'lib/features/menu/data/repositories/quarkus_menu_repository.dart',
  'lib/features/menu/domain/models/menu_catalog.dart',
  'lib/features/menu/presentation/viewmodels/menu_view_model.dart',
  'lib/features/note/data/objectbox/note_mapper.dart',
  'lib/features/note/data/objectbox/objectbox_notes_repository.dart',
  'lib/features/note/domain/models/note.dart',
  'lib/features/note/presentation/viewmodels/notes_view_model.dart',
  'lib/features/profile/data/images/avatar_png_converter.dart',
  'lib/features/profile/data/mappers/profile_response_mapper.dart',
  'lib/features/profile/data/persistence/profile_cache.dart',
  'lib/features/profile/data/repositories/avatar_multipart.dart',
  'lib/features/profile/data/repositories/quarkus_profile_repository.dart',
  'lib/features/profile/domain/errors/profile_failure.dart',
  'lib/features/profile/domain/models/profile.dart',
  'lib/features/profile/presentation/viewmodels/profile_view_model.dart',
  'lib/features/security/data/mappers/active_sessions_mapper.dart',
  'lib/features/security/data/persistence/objectbox_biometric_unlock_preferences.dart',
  'lib/features/security/data/repositories/local_auth_biometric_repository.dart',
  'lib/features/security/data/repositories/quarkus_security_account_repository.dart',
  'lib/features/security/domain/repositories/security_account_repository.dart',
  'lib/features/security/presentation/biometric_gate_controller.dart',
  'lib/features/security/presentation/viewmodels/security_view_model.dart',
  'lib/features/sync/data/modules/app_config_sync_module.dart',
  'lib/features/sync/data/persistence/sync_state_store.dart',
  'lib/features/sync/data/repositories/default_sync_repository.dart',
  'lib/features/sync/presentation/viewmodels/sync_view_model.dart',
  'lib/shared/domain/network/session_request_scope.dart',
  'lib/shared/data/network/connectivity_plus_adapter.dart',
  'lib/shared/data/network/device_user_agent.dart',
  'lib/shared/data/network/dio_failure_mapper.dart',
  'lib/shared/data/network/dio_http_transport.dart',
  'lib/shared/data/network/feature_read_backoff.dart',
  'lib/shared/data/network/protected_request.dart',
  'lib/shared/data/network/retry_after.dart',
  'lib/shared/data/network/http_server_reachability.dart',
  'lib/shared/data/persistence/account_scope.dart',
  'lib/shared/data/persistence/catalog_snapshots.dart',
  'lib/shared/data/persistence/localized_snapshot_store.dart',
  'lib/shared/data/platform/app_version_reader.dart',
  'lib/shared/data/security/flutter_secure_storage_adapter.dart',
  'lib/shared/domain/features/feature_badge.dart',
  'lib/shared/domain/network/accept_language.dart',
  'lib/shared/domain/network/cancellation_token.dart',
  'lib/shared/domain/network/http_request.dart',
  'lib/shared/domain/network/http_response.dart',
  'lib/shared/domain/network/iso_utc_parser.dart',
  'lib/shared/domain/network/network_failure.dart',
  'lib/shared/domain/network/session_generation.dart',
  'lib/shared/domain/version/app_version.dart',
  'lib/shared/presentation/design_system/tokens/ds_color_tokens.dart',
  'lib/shared/presentation/design_system/tokens/ds_layout_tokens.dart',
  'lib/shared/presentation/design_system/tokens/ds_typography_tokens.dart',
};

typedef Lines = ({int hit, int found});

int? parseMinimum(List<String> args) {
  if (args.isEmpty) return null;
  if (args.length != 1 ||
      !RegExp(r'^(?:[0-9]{1,2}|100)$').hasMatch(args.single)) {
    throw const FormatException(
      'Usage: dart run tool/check_coverage.dart [0-100]',
    );
  }
  return int.parse(args.single);
}

String sourcePath(String value, String root) {
  final path = value.replaceAll('\\', '/');
  final prefix = "${root.replaceAll('\\', '/')}/";
  final windows = RegExp(r'^[A-Za-z]:/').hasMatch(prefix);
  if (path.startsWith(prefix) ||
      (windows && path.toLowerCase().startsWith(prefix.toLowerCase()))) {
    return path.substring(prefix.length);
  }
  return path.startsWith('./') ? path.substring(2) : path;
}

Map<String, Lines> readLcov(String input, String root) {
  if (input.trim().isEmpty) throw const FormatException('Empty LCOV report');
  final result = <String, Lines>{};
  final entries = input
      .replaceAll('\r\n', '\n')
      .split(RegExp(r'^end_of_record$', multiLine: true));
  if (entries.removeLast().trim().isNotEmpty) {
    throw const FormatException('Unterminated LCOV record');
  }
  for (final entry in entries) {
    final rows = entry.trim().split('\n');
    if (!rows.first.startsWith('SF:')) {
      throw const FormatException('Missing source path');
    }
    final path = sourcePath(rows.first.substring(3), root);
    if (result.containsKey(path)) {
      throw FormatException('Duplicate file: $path');
    }
    final numbers = <int>{};
    var hit = 0;
    for (final row in rows.skip(1)) {
      if (row.startsWith('DA:')) {
        final match = RegExp(r'^DA:([1-9]\d*),(\d+)$').firstMatch(row);
        if (match == null || !numbers.add(int.parse(match[1]!))) {
          throw FormatException('Invalid or duplicate line in $path: $row');
        }
        if (int.parse(match[2]!) > 0) hit++;
      } else if (!row.startsWith('BRDA:') &&
          !row.startsWith('LF:') &&
          !row.startsWith('LH:')) {
        throw FormatException('Unexpected LCOV row: $row');
      }
    }
    if (rows.where((r) => r.startsWith('LF:')).singleOrNull !=
            'LF:${numbers.length}' ||
        rows.where((r) => r.startsWith('LH:')).singleOrNull != 'LH:$hit') {
      throw FormatException('Inconsistent line totals: $path');
    }
    result[path] = (hit: hit, found: numbers.length);
  }
  return result;
}

Lines summarize(Map<String, Lines> records, Set<String> files) {
  var hit = 0;
  var found = 0;
  for (final file in files) {
    hit += records[file]?.hit ?? 0;
    found += records[file]?.found ?? 0;
  }
  return (hit: hit, found: found);
}

String describe(Lines lines) => lines.found == 0
    ? 'N/A'
    : '${lines.hit}/${lines.found} (${(100 * lines.hit / lines.found).toStringAsFixed(2)}%)';

void checkBehavior(Map<String, Lines> records, int? minimum) {
  for (final file in behavior) {
    if ((records[file]?.hit ?? 0) == 0) {
      throw FormatException('Missing or untested behavior: $file');
    }
  }
  final lines = summarize(records, behavior);
  if (minimum != null && lines.hit * 100 < minimum * lines.found) {
    throw FormatException('Behavior coverage below $minimum%');
  }
}

void main(List<String> args) {
  try {
    final minimum = parseMinimum(args);
    final sources = Directory('lib')
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .map((f) => f.path.replaceAll('\\', '/'))
        .where((path) => path.endsWith('.dart'))
        .toSet();
    final records = readLcov(
      File('coverage/lcov.info').readAsStringSync(),
      Directory.current.path,
    );
    final unexpected = records.keys.toSet().difference(sources);
    if (unexpected.isNotEmpty) {
      throw FormatException('Unknown sources: $unexpected');
    }
    final authored = sources.where((path) => !generated(path)).toSet();
    stdout.writeln(
      'Authored lines reported: ${describe(summarize(records, authored))}',
    );
    stdout.writeln(
      'Application behavior: ${describe(summarize(records, behavior))}',
    );
    for (final file in authored.toList()..sort()) {
      if ((records[file]?.found ?? 0) == 0) {
        stdout.writeln('No line data: $file');
      }
    }
    checkBehavior(records, minimum);
    stdout.writeln('COVERAGE_CHECK=PASS');
  } on Exception catch (error) {
    stderr.writeln('COVERAGE_CHECK=FAIL: $error');
    exitCode = 1;
  }
}
