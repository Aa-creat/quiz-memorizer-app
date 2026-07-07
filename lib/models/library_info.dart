class LibraryInfo {
  const LibraryInfo({
    required this.id,
    required this.sourceDbName,
    required this.importedPath,
    required this.importedAt,
    required this.isActive,
    this.originalPath,
    this.dbBytes,
  });

  factory LibraryInfo.fromMap(Map<String, Object?> map) {
    return LibraryInfo(
      id: map['id'] as String? ?? '',
      sourceDbName: map['sourceDbName'] as String? ?? '',
      importedPath: map['importedPath'] as String? ?? '',
      importedAt: map['importedAt'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? false,
      originalPath: map['originalPath'] as String?,
    );
  }

  final String id;
  final String sourceDbName;
  final String importedPath;
  final String importedAt;
  final bool isActive;
  final String? originalPath;
  final List<int>? dbBytes;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'sourceDbName': sourceDbName,
      'importedPath': importedPath,
      'importedAt': importedAt,
      'isActive': isActive,
      'originalPath': originalPath,
    };
  }

  LibraryInfo copyWith({
    String? id,
    String? sourceDbName,
    String? importedPath,
    String? importedAt,
    bool? isActive,
    String? originalPath,
    List<int>? dbBytes,
  }) {
    return LibraryInfo(
      id: id ?? this.id,
      sourceDbName: sourceDbName ?? this.sourceDbName,
      importedPath: importedPath ?? this.importedPath,
      importedAt: importedAt ?? this.importedAt,
      isActive: isActive ?? this.isActive,
      originalPath: originalPath ?? this.originalPath,
      dbBytes: dbBytes ?? this.dbBytes,
    );
  }
}
