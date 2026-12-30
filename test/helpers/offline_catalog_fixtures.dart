import 'dart:convert';

String menuFixtureJson(String title) => jsonEncode({
  'generatedAt': '2026-12-29T12:00:00Z',
  'groups': [
    {
      'id': 'daily',
      'title': 'Dia a dia',
      'order': 1,
      'items': [
        {
          'featureId': 'tasks',
          'title': title,
          'description': 'Rotina salva offline',
          'icon': 'tasks',
          'order': 1,
          'minAppVersion': '1.0.0',
          'badgeCount': 2,
          'badgeTone': 'primary',
        },
      ],
    },
  ],
});

String homeFixtureJson(String title) => jsonEncode({
  'generatedAt': '2026-12-29T12:00:00Z',
  'widgets': [
    {
      'featureId': 'tasks',
      'title': title,
      'icon': 'tasks',
      'actionLabel': 'Ver tudo',
      'order': 1,
      'minAppVersion': '1.0.0',
      'status': 'OK',
      'schemaVersion': 1,
      'badgeCount': 2,
      'badgeTone': 'primary',
      'updatedAt': '2026-12-29T12:00:00Z',
      'summary': {'todayCount': 2},
    },
  ],
});
