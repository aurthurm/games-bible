import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import 'household.dart';

class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  String _pin = '';
  String _name = '';
  String _level = 'short';
  String? _message;
  bool _ready = false;
  List<HouseholdProfile> _profiles = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = ref.read(progressStoreProvider);
    final pin = await store.readMeta('parent_pin');
    final profiles = await householdProfiles(store);
    if (!mounted) return;
    setState(() {
      _ready = pin != null;
      _profiles = profiles;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Family profiles'),
        leading: IconButton(tooltip: 'Back', onPressed: () => context.go('/'), icon: const Icon(Icons.arrow_back)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('A parent manages profiles on this phone. There is no chat and no child social play.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('parent-pin'),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(hintText: _ready ? 'Parent pin' : 'Choose a 4 digit pin'),
            onChanged: (value) => _pin = value,
          ),
          const SizedBox(height: 8),
          if (!_ready)
            FilledButton(key: const Key('set-pin'), onPressed: _setPin, child: const Text('Save parent pin'))
          else ...[
            TextField(
              key: const Key('profile-name'),
              decoration: const InputDecoration(hintText: 'Profile name'),
              onChanged: (value) => _name = value,
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              key: const Key('profile-level'),
              value: _level,
              items: const [
                DropdownMenuItem(value: 'short', child: Text('Short')),
                DropdownMenuItem(value: 'standard', child: Text('Standard')),
              ],
              onChanged: (value) => setState(() => _level = value ?? 'short'),
            ),
            FilledButton(key: const Key('add-profile'), onPressed: _add, child: const Text('Add profile')),
          ],
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(_message!, key: const Key('family-message'), style: const TextStyle(color: BibleColors.muted)),
          ],
          for (final profile in _profiles)
            ListTile(title: Text(profile.name), subtitle: Text(profile.level == 'short' ? 'Short rounds' : 'Standard rounds')),
        ],
      ),
    );
  }

  Future<void> _setPin() async {
    final problem = pinProblem(_pin);
    if (problem != null) {
      setState(() => _message = problem);
      return;
    }
    await ref.read(progressStoreProvider).writeMeta('parent_pin', pinHash(_pin));
    setState(() {
      _ready = true;
      _message = 'Parent pin saved on this phone.';
    });
  }

  Future<void> _add() async {
    final problem = await saveHouseholdProfile(
      ref.read(progressStoreProvider),
      pin: _pin,
      name: _name,
      level: _level,
    );
    final profiles = await householdProfiles(ref.read(progressStoreProvider));
    setState(() {
      _message = problem ?? 'Profile saved. A short profile plays one question.';
      _profiles = profiles;
    });
  }
}
