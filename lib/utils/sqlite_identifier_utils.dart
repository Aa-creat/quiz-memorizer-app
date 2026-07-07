String quoteSqlIdentifier(String identifier) {
  return '"${identifier.replaceAll('"', '""')}"';
}

bool isSystemTableName(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty || trimmed.startsWith('sqlite_') || trimmed == 'android_metadata';
}

String trimSqlIdentifier(String identifier) {
  final parts = identifier.split('_');
  if (parts.length >= 3) {
    return parts.sublist(2).join('_').trim();
  }
  return identifier.trim();
}
