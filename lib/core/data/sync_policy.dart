class SyncWrite {
  const SyncWrite(this.data, {this.delete = false});
  final Map<String, dynamic> data;
  final bool delete;
}

/// Resolves versions before writing. Tombstones preserve the time of a removal.
SyncWrite? resolvePending(
  Map<String, dynamic>? current,
  Map<String, dynamic> operation,
) {
  final time = operation['updatedAt'] as int;
  if ((current?['updatedAt'] as int? ?? 0) > time) return null;
  final collection = operation['collection'];
  if (operation['delete'] == true) {
    if (collection == 'projects') {
      return current == null
          ? null
          : SyncWrite({...current, 'status': 'deleted', 'updatedAt': time});
    }
    if (collection == 'favorites') {
      final uid = operation['uid'] as String, id = operation['id'] as String;
      return SyncWrite({
        ...?current,
        'ownerId': uid,
        'profileId': id.substring(uid.length + 1),
        'savedAt': current?['savedAt'] ?? time,
        'deleted': true,
        'updatedAt': time,
      });
    }
    return const SyncWrite({}, delete: true);
  }
  return SyncWrite({
    ...Map<String, dynamic>.from(operation['data'] as Map),
    'updatedAt': time,
  });
}
