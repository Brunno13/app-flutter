/// Stable deployment key shared by secure storage and display snapshots.
String accountScope(String environment, Uri baseUrl) =>
    '$environment:${baseUrl.toString().replaceFirst(RegExp(r'/$'), '')}';
