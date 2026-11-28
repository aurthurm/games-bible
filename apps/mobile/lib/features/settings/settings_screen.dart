import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/settings.dart';
import '../../design_system/bible_theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final systemMotionOff = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          SwitchListTile(
            key: const Key('setting-sound'),
            title: const Text('Sound'),
            subtitle: const Text('A short click after each answer.'),
            value: settings.sound,
            onChanged: controller.setSound,
          ),
          SwitchListTile(
            key: const Key('setting-haptics'),
            title: const Text('Haptics'),
            subtitle: const Text('A buzz on the phone when an answer is right or wrong.'),
            value: settings.haptics,
            onChanged: controller.setHaptics,
          ),
          SwitchListTile(
            key: const Key('setting-motion'),
            title: const Text('Motion'),
            subtitle: Text(
              systemMotionOff
                  ? 'Off, because this phone is set to reduce motion.'
                  : 'Answer reveals, the progress bar, and the finish badge move.',
            ),
            value: settings.motion && !systemMotionOff,
            onChanged: systemMotionOff ? null : controller.setMotion,
          ),
          SwitchListTile(
            key: const Key('setting-tilt'),
            title: const Text('Tilt to score'),
            subtitle: const Text('In Heads Up, tilt the phone down for correct and up to pass.'),
            value: settings.tilt,
            onChanged: controller.setTilt,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'These stay on this phone. Right and wrong are always shown with an icon and words, not colour alone.',
              style: TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
