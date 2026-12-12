import '../../../core/enums/sync_status.dart';

class Category {
  const Category({
    required this.id,
    required this.name,
    this.serverId,
    this.syncStatus = SyncStatus.synced,
    this.originalName,
    this.createUncertain = false,
  });

  /// Stable UI/local identifier, distinct from the identifier on the server.
  final String id;
  final String name;
  final String? serverId;
  final SyncStatus syncStatus;
  final String? originalName;

  /// Persisted BEFORE POST; a crash or ambiguous response must not duplicate it.
  final bool createUncertain;

  factory Category.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('Invalid category');
    final id =
        json['id'] ?? json['Id'] ?? json['categoryId'] ?? json['CategoryId'];
    final name =
        json['name'] ??
        json['Name'] ??
        json['categoryName'] ??
        json['CategoryName'];
    if ((id is! String && id is! num) ||
        id.toString().trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException('Missing category id/name');
    }
    return Category(id: id.toString(), name: name, serverId: id.toString());
  }

  Map<String, Object?> toLocalJson() => {
    'id': id,
    'name': name,
    'serverId': serverId,
    'status': syncStatus.name,
    'originalName': originalName,
    'createUncertain': createUncertain,
  };

  factory Category.fromLocalJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    name: json['name'] as String,
    serverId: json['serverId'] as String?,
    syncStatus: SyncStatus.values.byName(json['status'] as String),
    originalName: json['originalName'] as String?,
    createUncertain: json['createUncertain'] as bool? ?? false,
  );

  Category confirmed(String remoteId, String remoteName) =>
      Category(id: id, name: remoteName, serverId: remoteId);

  Category withUncertain(bool value) => Category(
    id: id,
    name: name,
    serverId: serverId,
    syncStatus: syncStatus,
    originalName: originalName,
    createUncertain: value,
  );
}
