/// Audio capture settings shared by the capture layer and (later) pitch
/// detection.
///
/// The confirmed 17-tine C kalimba in SPEC.md spans C4 (261.63 Hz, tine 9)
/// to E6 (1318.51 Hz, tine 17). A 44.1 kHz mono stream resolves that range
/// comfortably: the highest target is far below the 22.05 kHz Nyquist limit,
/// and a 2048-sample frame holds about 10 cycles of the lowest tine.
class AudioConfig {
  const AudioConfig({this.sampleRate = 44100, this.channels = 1});

  /// Samples per second.
  final int sampleRate;

  /// Number of interleaved channels. The tuner only needs mono.
  final int channels;

  /// Lowest note on the instrument (tine 9, C4), in Hz.
  static const double lowestTargetHz = 261.63;

  /// Highest note on the instrument (tine 17, E6), in Hz.
  static const double highestTargetHz = 1318.51;

  /// Highest frequency this configuration can represent.
  double get nyquistHz => sampleRate / 2;
}
