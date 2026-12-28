import 'package:flutter/material.dart';

import 'audio/audio_capture.dart';
import 'audio/capture_controller.dart';
import 'ui/mic_check_screen.dart';

void main() {
  runApp(ChromaKalimbaApp(capture: MicAudioCapture()));
}

/// ChromaKalimba: a tuner for the 17-key C kalimba (see SPEC.md).
///
/// Step 2 of the build: the app asks for the microphone with a plain
/// explanation and shows a live signal level. Pitch detection, note
/// mapping and the tuner screen arrive in Steps 3-5.
class ChromaKalimbaApp extends StatefulWidget {
  const ChromaKalimbaApp({super.key, required this.capture});

  final AudioCapture capture;

  @override
  State<ChromaKalimbaApp> createState() => _ChromaKalimbaAppState();
}

class _ChromaKalimbaAppState extends State<ChromaKalimbaApp> {
  late final CaptureController _controller = CaptureController(widget.capture);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChromaKalimba',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: MicCheckScreen(controller: _controller),
    );
  }
}
