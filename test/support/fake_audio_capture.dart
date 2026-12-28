import 'dart:async';
import 'dart:typed_data';

import 'package:chromakalimba/audio/audio_capture.dart';
import 'package:chromakalimba/audio/audio_config.dart';

/// Test double for the microphone.
class FakeAudioCapture implements AudioCapture {
  FakeAudioCapture({this.allow = true, this.startError});

  bool allow;
  Object? startError;
  int permissionRequests = 0;
  int starts = 0;
  int stops = 0;
  bool disposed = false;
  StreamController<Float64List>? _ctrl;

  @override
  AudioConfig get config => const AudioConfig();

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<Stream<Float64List>> start() async {
    if (startError != null) throw startError!;
    starts++;
    _ctrl = StreamController<Float64List>();
    return _ctrl!.stream;
  }

  /// Pushes one block of samples as if the mic heard it.
  void emit(List<double> samples) => _ctrl!.add(Float64List.fromList(samples));

  void emitError(Object e) => _ctrl!.addError(e);

  @override
  Future<void> stop() async {
    stops++;
    await _ctrl?.close();
  }

  @override
  Future<void> dispose() async => disposed = true;
}
