import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio_capture.dart';
import 'signal_level.dart';

/// Where the microphone flow currently stands.
enum CaptureStatus {
  /// Not asked for the microphone yet.
  idle,

  /// Waiting on the system permission prompt.
  requestingPermission,

  /// The user said no; they need to allow it in Settings.
  permissionDenied,

  /// Live audio is coming in.
  listening,

  /// Capture was running and has been stopped.
  stopped,

  /// Something went wrong starting or running capture.
  error,
}

/// Drives the microphone: asks permission, starts and stops capture, and
/// keeps a live, smoothed signal level for the UI.
class CaptureController extends ChangeNotifier {
  CaptureController(this._capture, {LevelMeter? meter})
    : _meter = meter ?? LevelMeter();

  final AudioCapture _capture;
  final LevelMeter _meter;
  StreamSubscription<Float64List>? _sub;

  CaptureStatus _status = CaptureStatus.idle;
  SignalLevel _lastLevel = SignalLevel.silent;
  int _blocksReceived = 0;
  String? _errorMessage;
  bool _disposed = false;

  CaptureStatus get status => _status;

  /// Smoothed meter position, 0.0 to 1.0.
  double get meterValue => _meter.value;

  /// Level of the most recent block.
  SignalLevel get lastLevel => _lastLevel;

  /// How many audio blocks have arrived since capture started; proof that
  /// sound is really reaching the app.
  int get blocksReceived => _blocksReceived;

  String? get errorMessage => _errorMessage;

  bool get isListening => _status == CaptureStatus.listening;

  /// Asks for the microphone if needed, then starts listening.
  Future<void> start() async {
    if (_status == CaptureStatus.listening ||
        _status == CaptureStatus.requestingPermission) {
      return;
    }
    _set(CaptureStatus.requestingPermission);
    final bool allowed;
    try {
      allowed = await _capture.requestPermission();
    } catch (e) {
      _fail('Could not ask for the microphone: $e');
      return;
    }
    if (!allowed) {
      _set(CaptureStatus.permissionDenied);
      return;
    }
    try {
      final stream = await _capture.start();
      _blocksReceived = 0;
      _meter.reset();
      _lastLevel = SignalLevel.silent;
      _sub = stream.listen(
        _onBlock,
        onError: (Object e) => _fail('The microphone stopped: $e'),
      );
      _set(CaptureStatus.listening);
    } catch (e) {
      _fail('Could not start the microphone: $e');
    }
  }

  /// Stops listening and drops the meter to zero.
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    if (_status == CaptureStatus.listening) {
      try {
        await _capture.stop();
      } catch (_) {
        // Stopping is best-effort; the subscription is already gone.
      }
    }
    _meter.reset();
    _lastLevel = SignalLevel.silent;
    _set(CaptureStatus.stopped);
  }

  void _onBlock(Float64List samples) {
    _blocksReceived++;
    _lastLevel = SignalLevel.measure(samples);
    _meter.update(_lastLevel);
    _notify();
  }

  void _fail(String message) {
    _errorMessage = message;
    _set(CaptureStatus.error);
  }

  void _set(CaptureStatus s) {
    _status = s;
    if (s != CaptureStatus.error) _errorMessage = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _capture.dispose();
    super.dispose();
  }
}
