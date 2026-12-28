import 'dart:typed_data';

import 'package:chromakalimba/audio/pcm.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List pcm(List<int> values) {
  final b = ByteData(values.length * 2);
  for (var i = 0; i < values.length; i++) {
    b.setInt16(i * 2, values[i], Endian.little);
  }
  return b.buffer.asUint8List();
}

void main() {
  group('pcm16LeToSamples', () {
    test('converts full-scale and zero values', () {
      final s = pcm16LeToSamples(pcm([0, 32767, -32768, 16384]));
      expect(s.length, 4);
      expect(s[0], 0.0);
      expect(s[1], closeTo(1.0, 1e-4));
      expect(s[2], -1.0);
      expect(s[3], 0.5);
    });

    test('reads little-endian byte order', () {
      // 0x0100 = 256, stored low byte first.
      final s = pcm16LeToSamples(Uint8List.fromList([0x00, 0x01]));
      expect(s.single, 256 / 32768);
    });

    test('ignores a trailing odd byte', () {
      final bytes = Uint8List.fromList([
        ...pcm([1000]),
        0x7f,
      ]);
      expect(pcm16LeToSamples(bytes).length, 1);
    });

    test('empty input gives no samples', () {
      expect(pcm16LeToSamples(Uint8List(0)), isEmpty);
    });

    test('averages stereo down to mono', () {
      final s = pcm16LeToSamples(pcm([16384, 0, -16384, -16384]), channels: 2);
      expect(s, [0.25, -0.5]);
    });

    test('rejects zero channels', () {
      expect(
        () => pcm16LeToSamples(Uint8List(4), channels: 0),
        throwsArgumentError,
      );
    });
  });
}
