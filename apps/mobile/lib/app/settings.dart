import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Feel settings kept on this device. Reduced motion in the system always wins over [motion].
class GameSettings {
  const GameSettings({this.sound = false, this.haptics = true, this.motion = true, this.tilt = true});

  final bool sound;
  final bool haptics;
  final bool motion;
  final bool tilt;

  GameSettings copyWith({bool? sound, bool? haptics, bool? motion, bool? tilt}) {
    return GameSettings(
      sound: sound ?? this.sound,
      haptics: haptics ?? this.haptics,
      motion: motion ?? this.motion,
      tilt: tilt ?? this.tilt,
    );
  }
}

const soundSettingKey = 'setting:sound';
const hapticsSettingKey = 'setting:haptics';
const motionSettingKey = 'setting:motion';
const tiltSettingKey = 'setting:tilt';

class SettingsController extends Notifier<GameSettings> {
  var _changed = false;

  @override
  GameSettings build() {
    _load();
    return const GameSettings();
  }

  Future<void> _load() async {
    final store = ref.read(progressStoreProvider);
    final sound = await store.readMeta(soundSettingKey);
    final haptics = await store.readMeta(hapticsSettingKey);
    final motion = await store.readMeta(motionSettingKey);
    final tilt = await store.readMeta(tiltSettingKey);
    if (!ref.mounted || _changed) return;
    state = GameSettings(
      sound: sound == null ? state.sound : sound == 'on',
      haptics: haptics == null ? state.haptics : haptics == 'on',
      motion: motion == null ? state.motion : motion == 'on',
      tilt: tilt == null ? state.tilt : tilt == 'on',
    );
  }

  Future<void> setSound(bool value) => _save(soundSettingKey, value, state.copyWith(sound: value));

  Future<void> setHaptics(bool value) => _save(hapticsSettingKey, value, state.copyWith(haptics: value));

  Future<void> setMotion(bool value) => _save(motionSettingKey, value, state.copyWith(motion: value));

  Future<void> setTilt(bool value) => _save(tiltSettingKey, value, state.copyWith(tilt: value));

  Future<void> _save(String key, bool value, GameSettings next) async {
    _changed = true;
    state = next;
    await ref.read(progressStoreProvider).writeMeta(key, value ? 'on' : 'off');
  }
}

final settingsProvider = NotifierProvider<SettingsController, GameSettings>(SettingsController.new);
