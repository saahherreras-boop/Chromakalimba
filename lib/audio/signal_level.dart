import 'dart:math' as math;

/// Loudness of one block of audio.
class SignalLevel {
  const SignalLevel({required this.rms, required this.peak});

  /// A level representing silence.
  static const SignalLevel silent = SignalLevel(rms: 0, peak: 0);

  /// Root-mean-square amplitude, 0.0 to 1.0.
  final double rms;

  /// Largest absolute sample, 0.0 to 1.0.
  final double peak;

  /// Floor used for decibel readings, so silence is a finite number.
  static const double floorDb = -90;

  /// RMS level in decibels relative to full scale (0 dBFS = loudest).
  double get rmsDb => amplitudeToDb(rms);

  /// Converts a linear amplitude to dBFS, clamped at [floorDb].
  static double amplitudeToDb(double amplitude) {
    if (amplitude <= 0) return floorDb;
    final db = 20 * math.log(amplitude) / math.ln10;
    return db < floorDb ? floorDb : db;
  }

  /// Measures a block of samples in the range [-1, 1].
  static SignalLevel measure(List<double> samples) {
    if (samples.isEmpty) return silent;
    var sumSquares = 0.0;
    var peak = 0.0;
    for (final s in samples) {
      sumSquares += s * s;
      final a = s.abs();
      if (a > peak) peak = a;
    }
    return SignalLevel(rms: math.sqrt(sumSquares / samples.length), peak: peak);
  }
}

/// Turns a stream of block levels into a steady 0.0-1.0 meter value.
///
/// Kalimba tines strike hard and decay fast, so the meter rises instantly
/// (attack) and falls back gently (release) so the reading can be seen.
class LevelMeter {
  LevelMeter({this.minDb = -60, this.maxDb = 0, this.releasePerBlock = 0.15})
    : assert(maxDb > minDb),
      assert(releasePerBlock > 0 && releasePerBlock <= 1);

  /// Level shown as an empty meter.
  final double minDb;

  /// Level shown as a full meter.
  final double maxDb;

  /// Fraction of the gap closed per block when the level is falling.
  final double releasePerBlock;

  double _value = 0;

  /// Current meter position, 0.0 (silent) to 1.0 (full scale).
  double get value => _value;

  /// Maps a dBFS reading onto the 0.0-1.0 meter scale.
  double normalize(double db) {
    final v = (db - minDb) / (maxDb - minDb);
    return v.clamp(0.0, 1.0).toDouble();
  }

  /// Feeds one block level and returns the new meter value.
  double update(SignalLevel level) {
    final target = normalize(level.rmsDb);
    if (target >= _value) {
      _value = target;
    } else {
      _value += (target - _value) * releasePerBlock;
    }
    return _value;
  }

  /// Returns the meter to empty.
  void reset() => _value = 0;
}
