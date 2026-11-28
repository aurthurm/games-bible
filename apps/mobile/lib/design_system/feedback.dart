import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';

/// Animation runs only when the player allows it and the system does not ask for less.
bool motionOn(BuildContext context, WidgetRef ref) {
  return ref.watch(settingsProvider.select((settings) => settings.motion)) && !MediaQuery.disableAnimationsOf(context);
}

Duration motionDuration(BuildContext context, WidgetRef ref, [Duration duration = const Duration(milliseconds: 220)]) {
  return motionOn(context, ref) ? duration : Duration.zero;
}

/// Haptic and click for one settled answer, each behind its own setting.
void playFeedback(WidgetRef ref, {required bool correct}) {
  final settings = ref.read(settingsProvider);
  if (settings.haptics) {
    if (correct) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }
  if (settings.sound) {
    SystemSound.play(correct ? SystemSoundType.click : SystemSoundType.alert);
  }
}
