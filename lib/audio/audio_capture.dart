import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'audio_config.dart';
import 'pcm.dart';

/// A source of live microphone audio.
///
/// The app talks to this interface, not to the plugin directly, so the
/// capture logic can be unit-tested with a fake source and no device.
abstract class AudioCapture {
  /// Settings this source captures with.
  AudioConfig get config;

  /// Whether the microphone may be used. Asks the user if they have not
  /// answered yet; returns false if they said no.
  Future<bool> requestPermission();

  /// Starts capturing. Each event is one block of mono samples in [-1, 1].
  Future<Stream<Float64List>> start();

  /// Stops capturing.
  Future<void> stop();

  /// Releases the microphone for good.
  Future<void> dispose();
}

/// Real microphone capture using the `record` plugin (Android and iOS).
class MicAudioCapture implements AudioCapture {
  MicAudioCapture({this.config = const AudioConfig(), AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  @override
  final AudioConfig config;

  final AudioRecorder _recorder;

  @override
  Future<bool> requestPermission() => _recorder.hasPermission();

  @override
  Future<Stream<Float64List>> start() async {
    final raw = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: config.sampleRate,
        numChannels: config.channels,
        // A tuner needs the raw tine sound: no gain riding or noise gating.
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
      ),
    );
    return raw.map(
      (bytes) => pcm16LeToSamples(bytes, channels: config.channels),
    );
  }

  @override
  Future<void> stop() async {
    await _recorder.stop();
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}
