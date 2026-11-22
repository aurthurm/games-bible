/// Gates for features that are not compliant to ship in this build.
///
/// Turning one on requires the matching rights, privacy, or payment work.
/// The About screen reads these values so a flag cannot be enabled silently.
abstract final class FeatureFlags {
  static const multiplayer = false;
  static const backendSync = false;
  static const subscriptions = false;
  static const diamondsGiftsPayouts = false;
  static const aiScripture = false;
  static const childSocial = false;
  static const publicDistribution = false;
}
