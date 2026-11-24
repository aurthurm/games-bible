/// Optional book name already stored on a pack item. Absent or blank is null.
String? readPackBook(Map<String, Object?> json) {
  final value = json['book'];
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// One short line from the pack, when the item has it.
///
/// `teaching` is used when both `teaching` and `learned` are present.
/// A missing or blank field is omitted. Nothing is written in its place.
String? readPackTeaching(Map<String, Object?> json) {
  for (final key in ['teaching', 'learned']) {
    final value = json[key];
    if (value is! String) continue;
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) return trimmed;
  }
  return null;
}
