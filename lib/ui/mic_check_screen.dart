import 'package:flutter/material.dart';

import '../audio/capture_controller.dart';

/// Plain-language reason shown before the system microphone prompt.
const String micExplanation =
    'ChromaKalimba needs your microphone to hear each tine when you strike '
    'it, so it can tell you whether to tap it up or down. Sound is only '
    'listened to while this screen is open. Nothing is recorded, saved, '
    'or sent anywhere.';

/// Step 2 screen: explains the microphone, asks for it, and shows a live
/// signal level so you can see the app hearing the kalimba.
class MicCheckScreen extends StatefulWidget {
  const MicCheckScreen({super.key, required this.controller});

  final CaptureController controller;

  @override
  State<MicCheckScreen> createState() => _MicCheckScreenState();
}

class _MicCheckScreenState extends State<MicCheckScreen> {
  @override
  void dispose() {
    widget.controller.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ChromaKalimba')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) => _body(context),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    switch (c.status) {
      case CaptureStatus.listening:
        final pct = (c.meterValue * 100).round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Listening',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Strike any tine. The bar should jump, then fade as the note '
              'rings out.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: 96,
                  child: _LevelBar(value: c.meterValue),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Level $pct%  (${c.lastLevel.rmsDb.toStringAsFixed(0)} dB)',
              key: const Key('levelReadout'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            _BigButton(label: 'Stop listening', onPressed: c.stop),
          ],
        );
      case CaptureStatus.permissionDenied:
        return _Message(
          title: 'Microphone is off',
          body:
              'ChromaKalimba cannot hear the kalimba without the microphone. '
              'Turn it on for ChromaKalimba in your phone\'s Settings, then '
              'come back and try again.',
          buttonLabel: 'Try again',
          onPressed: c.start,
        );
      case CaptureStatus.error:
        return _Message(
          title: 'Something went wrong',
          body: c.errorMessage ?? 'The microphone could not start.',
          buttonLabel: 'Try again',
          onPressed: c.start,
        );
      case CaptureStatus.requestingPermission:
        return const Center(child: CircularProgressIndicator());
      case CaptureStatus.idle:
      case CaptureStatus.stopped:
        return _Message(
          title: 'Let ChromaKalimba hear your kalimba',
          body: micExplanation,
          buttonLabel: 'Allow microphone',
          onPressed: c.start,
        );
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.mic, size: 72),
        const SizedBox(height: 24),
        Text(
          title,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Text(
          body,
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        _BigButton(label: buttonLabel, onPressed: onPressed),
      ],
    );
  }
}

/// Large tap target: the player's hands are busy with the instrument.
class _BigButton extends StatelessWidget {
  const _BigButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: FilledButton(
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}

class _LevelBar extends StatelessWidget {
  const _LevelBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: value.clamp(0.0, 1.0),
          widthFactor: 1,
          child: Container(
            key: const Key('levelBarFill'),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }
}
