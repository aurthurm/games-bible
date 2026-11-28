enum TiltGesture { down, up }

/// Turns a stream of screen-axis readings into one gesture per tilt.
///
/// A reading is the acceleration along the axis out of the screen, in m/s².
/// Near zero the phone is upright, as when held to the forehead. Negative means
/// the screen faces the floor, positive means it faces the ceiling. A gesture
/// fires once, then the phone must come back near upright before the next.
class TiltDetector {
  TiltDetector({this.threshold = 6.5, this.neutral = 3.5});

  final double threshold;
  final double neutral;
  var _armed = false;

  /// The gesture this reading completes, or null.
  TiltGesture? update(double reading) {
    if (reading.abs() <= neutral) {
      _armed = true;
      return null;
    }
    if (!_armed) return null;
    if (reading <= -threshold) {
      _armed = false;
      return TiltGesture.down;
    }
    if (reading >= threshold) {
      _armed = false;
      return TiltGesture.up;
    }
    return null;
  }

  /// Wait for the neutral position again, for example when a round starts.
  void reset() => _armed = false;
}
