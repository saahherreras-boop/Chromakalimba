import 'dart:typed_data';

/// Converts raw little-endian signed 16-bit PCM bytes into samples in the
/// range [-1.0, 1.0).
///
/// If [channels] is greater than 1, channels are averaged down to mono.
/// A trailing partial frame (odd byte or incomplete channel group) is
/// ignored rather than misread.
Float64List pcm16LeToSamples(Uint8List bytes, {int channels = 1}) {
  if (channels < 1) {
    throw ArgumentError.value(channels, 'channels', 'must be at least 1');
  }
  final frameBytes = 2 * channels;
  final frames = bytes.lengthInBytes ~/ frameBytes;
  final data = ByteData.sublistView(bytes);
  final out = Float64List(frames);
  for (var f = 0; f < frames; f++) {
    var sum = 0.0;
    for (var c = 0; c < channels; c++) {
      sum += data.getInt16(f * frameBytes + c * 2, Endian.little) / 32768.0;
    }
    out[f] = sum / channels;
  }
  return out;
}
