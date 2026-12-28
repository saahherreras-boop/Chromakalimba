import 'dart:math' as math;

import 'package:chromakalimba/audio/audio_config.dart';
import 'package:chromakalimba/audio/signal_level.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every target pitch from the confirmed 17-tine layout in SPEC.md,
/// tine 1 (right edge) through tine 17 (left edge).
const tineHz = <double>[
  1174.66, 987.77, 783.99, 659.25, 523.25, 440.00, 349.23, 293.66, //
  261.63, 329.63, 392.00, 493.88, 587.33, 698.46, 880.00, 1046.50, 1318.51,
];

List<double> sine(double hz, double amp, {int n = 4410, int rate = 44100}) =>
    List.generate(n, (i) => amp * math.sin(2 * math.pi * hz * i / rate));

void main() {
  group('SignalLevel.measure', () {
    test('silence is zero and floors in dB', () {
      final l = SignalLevel.measure(List.filled(1024, 0.0));
      expect(l.rms, 0);
      expect(l.peak, 0);
      expect(l.rmsDb, SignalLevel.floorDb);
    });

    test('empty block counts as silence', () {
      expect(SignalLevel.measure(const []).rms, 0);
    });

    test('full-scale square wave is 0 dBFS', () {
      final l = SignalLevel.measure(
        List.generate(100, (i) => i.isEven ? 1.0 : -1.0),
      );
      expect(l.rms, closeTo(1, 1e-12));
      expect(l.rmsDb, closeTo(0, 1e-9));
    });

    test('sine RMS is amplitude / sqrt(2) at every kalimba tine pitch', () {
      for (final hz in tineHz) {
        final l = SignalLevel.measure(sine(hz, 0.5));
        expect(l.rms, closeTo(0.5 / math.sqrt2, 0.003), reason: '$hz Hz');
        expect(l.peak, closeTo(0.5, 0.01), reason: '$hz Hz');
      }
    });

    test('halving amplitude drops about 6 dB', () {
      final a = SignalLevel.measure(sine(440, 0.8)).rmsDb;
      final b = SignalLevel.measure(sine(440, 0.4)).rmsDb;
      expect(a - b, closeTo(6.02, 0.05));
    });

    test('negative samples count toward peak', () {
      expect(SignalLevel.measure([0.1, -0.9, 0.3]).peak, 0.9);
    });
  });

  group('LevelMeter', () {
    test('maps dB range onto 0..1 and clamps', () {
      final m = LevelMeter(minDb: -60, maxDb: 0);
      expect(m.normalize(-60), 0);
      expect(m.normalize(-30), 0.5);
      expect(m.normalize(0), 1);
      expect(m.normalize(-90), 0);
      expect(m.normalize(6), 1);
    });

    test('jumps up instantly when a tine is struck', () {
      final m = LevelMeter();
      final v = m.update(SignalLevel.measure(sine(523.25, 0.5)));
      expect(
        v,
        closeTo(m.normalize(20 * math.log(0.5 / math.sqrt2) / math.ln10), 0.01),
      );
    });

    test('falls back gradually, not instantly, as the note decays', () {
      final m = LevelMeter(releasePerBlock: 0.2);
      final loud = m.update(SignalLevel.measure(sine(261.63, 0.9)));
      final after1 = m.update(SignalLevel.silent);
      expect(after1, lessThan(loud));
      expect(after1, closeTo(loud * 0.8, 1e-9));
      for (var i = 0; i < 60; i++) {
        m.update(SignalLevel.silent);
      }
      expect(m.value, lessThan(0.01));
    });

    test('reset empties the meter', () {
      final m = LevelMeter()..update(SignalLevel.measure(sine(440, 1)));
      m.reset();
      expect(m.value, 0);
    });
  });

  group('AudioConfig', () {
    test('default capture covers the whole instrument', () {
      const c = AudioConfig();
      expect(c.channels, 1);
      expect(c.nyquistHz, greaterThan(AudioConfig.highestTargetHz * 4));
      expect(AudioConfig.lowestTargetHz, tineHz.reduce(math.min));
      expect(AudioConfig.highestTargetHz, tineHz.reduce(math.max));
    });
  });
}
