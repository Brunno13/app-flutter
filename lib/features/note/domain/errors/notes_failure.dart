/// Storage failures exposed to callers without database-specific details.
enum NotesFailure implements Exception { notFound, storage }
