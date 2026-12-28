import 'package:chromakalimba/audio/capture_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_audio_capture.dart';

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  test('starts idle', () {
    final c = CaptureController(FakeAudioCapture());
    expect(c.status, CaptureStatus.idle);
    expect(c.meterValue, 0);
  });

  test('asks permission, then listens', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await c.start();
    expect(mic.permissionRequests, 1);
    expect(mic.starts, 1);
    expect(c.status, CaptureStatus.listening);
    expect(c.isListening, isTrue);
  });

  test('denied permission does not start the mic', () async {
    final mic = FakeAudioCapture(allow: false);
    final c = CaptureController(mic);
    await c.start();
    expect(c.status, CaptureStatus.permissionDenied);
    expect(mic.starts, 0);
  });

  test('can retry after the user turns the mic on', () async {
    final mic = FakeAudioCapture(allow: false);
    final c = CaptureController(mic);
    await c.start();
    mic.allow = true;
    await c.start();
    expect(c.status, CaptureStatus.listening);
  });

  test('live audio moves the level meter', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    var notifications = 0;
    c.addListener(() => notifications++);
    await c.start();
    mic.emit(List.generate(1024, (i) => i.isEven ? 0.5 : -0.5));
    await pump();
    expect(c.blocksReceived, 1);
    expect(c.lastLevel.rms, closeTo(0.5, 1e-9));
    expect(c.meterValue, greaterThan(0.8));
    expect(notifications, greaterThan(2));
  });

  test('silence keeps the meter at zero', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await c.start();
    mic.emit(List.filled(1024, 0.0));
    await pump();
    expect(c.blocksReceived, 1);
    expect(c.meterValue, 0);
  });

  test('stop releases the mic and empties the meter', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await c.start();
    mic.emit(List.filled(512, 0.7));
    await pump();
    await c.stop();
    expect(mic.stops, 1);
    expect(c.status, CaptureStatus.stopped);
    expect(c.meterValue, 0);
  });

  test('start twice does not open the mic twice', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await c.start();
    await c.start();
    expect(mic.starts, 1);
  });

  test('a failure to start is reported, not thrown', () async {
    final mic = FakeAudioCapture(startError: StateError('busy'));
    final c = CaptureController(mic);
    await c.start();
    expect(c.status, CaptureStatus.error);
    expect(c.errorMessage, contains('busy'));
  });

  test('a stream error mid-capture is reported', () async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await c.start();
    mic.emitError(Exception('unplugged'));
    await pump();
    expect(c.status, CaptureStatus.error);
    expect(c.errorMessage, contains('unplugged'));
  });

  test('dispose releases the microphone', () async {
    final mic = FakeAudioCapture();
    CaptureController(mic).dispose();
    expect(mic.disposed, isTrue);
  });
}
