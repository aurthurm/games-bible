import 'dart:convert';

import '../progress/progress_store.dart';

class HouseholdProfile {
  const HouseholdProfile({required this.id, required this.name, required this.level});

  final String id;
  final String name;
  final String level;

  Map<String, String> toJson() => {'id': id, 'name': name, 'level': level};

  factory HouseholdProfile.fromJson(Map<String, Object?> json) {
    return HouseholdProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      level: json['level'] as String,
    );
  }
}

String? pinProblem(String pin) {
  if (!RegExp(r'^\d{4}$').hasMatch(pin)) return 'Use a 4 digit pin.';
  return null;
}

String pinHash(String pin) {
  var hash = 0x811c9dc5;
  for (final unit in pin.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash.toRadixString(16);
}

Future<String> householdLevel(ProgressStore store) async {
  final active = await store.readMeta('active_profile');
  if (active == null || active.isEmpty) return 'standard';
  for (final profile in await householdProfiles(store)) {
    if (profile.id == active) return profile.level;
  }
  return 'standard';
}

Future<List<HouseholdProfile>> householdProfiles(ProgressStore store) async {
  final raw = await store.readMeta('profiles');
  if (raw == null || raw.isEmpty) return const [];
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  return [
    for (final entry in decoded)
      if (entry is Map) HouseholdProfile.fromJson(Map<String, Object?>.from(entry)),
  ];
}

Future<String?> saveHouseholdProfile(
  ProgressStore store, {
  required String pin,
  required String name,
  required String level,
}) async {
  final problem = pinProblem(pin);
  if (problem != null) return problem;
  final saved = await store.readMeta('parent_pin');
  if (saved == null) return 'Set a parent pin first.';
  if (saved != pinHash(pin)) return 'That pin does not match.';
  final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.length < 2 || clean.length > 24) return 'Use a name of 2 to 24 letters.';
  if (level != 'short' && level != 'standard') return 'Choose short or standard.';
  final profiles = [...await householdProfiles(store)];
  profiles.add(HouseholdProfile(id: 'pf_${profiles.length + 1}', name: clean, level: level));
  await store.writeMeta('profiles', jsonEncode([for (final profile in profiles) profile.toJson()]));
  await store.writeMeta('active_profile', profiles.last.id);
  return null;
}
