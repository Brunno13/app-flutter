import 'dart:convert';

import 'package:app_flutter/features/security/domain/errors/security_failure.dart';
import 'package:app_flutter/features/security/domain/models/active_session.dart';

/// Strict parser for `GET /auth/sessions` payloads (AQK-13 / v1.5.0).
abstract final class ActiveSessionsMapper {
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static final RegExp _utcPattern = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,6}))?Z$',
  );

  static bool isValidUuid(String value) => _uuidPattern.hasMatch(value);

  static List<ActiveSession> parseList(String rawBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw const UnexpectedResponseFailure();
    }
    if (decoded is! Map<String, Object?>) {
      throw const UnexpectedResponseFailure();
    }
    final rawSessions = decoded['sessions'];
    if (rawSessions is! List<Object?>) {
      throw const UnexpectedResponseFailure();
    }
    final sessions = <ActiveSession>[];
    final seenIds = <String>{};
    for (final entry in rawSessions) {
      if (entry is! Map<String, Object?>) {
        throw const UnexpectedResponseFailure();
      }
      final id = entry['id'];
      final current = entry['current'];
      final userAgent = entry['userAgent'];
      final ipAddress = entry['ipAddress'];
      final createdAt = _parseUtc(entry['createdAt']);
      final lastUsedAt = _parseUtc(entry['lastUsedAt']);
      final expiresAt = _parseUtc(entry['expiresAt']);
      if (id is! String ||
          !isValidUuid(id) ||
          !seenIds.add(id) ||
          current is! bool ||
          (userAgent != null && userAgent is! String) ||
          (ipAddress != null && ipAddress is! String) ||
          createdAt == null ||
          lastUsedAt == null ||
          expiresAt == null) {
        throw const UnexpectedResponseFailure();
      }
      sessions.add(
        ActiveSession(
          id: id,
          current: current,
          userAgent: userAgent as String?,
          ipAddress: ipAddress as String?,
          createdAt: createdAt,
          lastUsedAt: lastUsedAt,
          expiresAt: expiresAt,
        ),
      );
    }
    sessions.sort((a, b) {
      if (a.current != b.current) {
        return a.current ? -1 : 1;
      }
      final byLastUsed = b.lastUsedAt.compareTo(a.lastUsedAt);
      if (byLastUsed != 0) return byLastUsed;
      return a.id.compareTo(b.id);
    });
    return List.unmodifiable(sessions);
  }

  static DateTime? _parseUtc(Object? raw) {
    if (raw is! String) return null;
    final match = _utcPattern.firstMatch(raw);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final second = int.parse(match.group(6)!);
    if (month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final parsed = DateTime.tryParse(raw);
    if (parsed == null || !parsed.isUtc) return null;
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }
}
