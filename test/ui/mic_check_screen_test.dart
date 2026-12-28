import 'package:chromakalimba/audio/capture_controller.dart';
import 'package:chromakalimba/main.dart';
import 'package:chromakalimba/ui/mic_check_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_audio_capture.dart';

void main() {
  testWidgets('explains why the mic is needed before asking', (tester) async {
    final mic = FakeAudioCapture();
    await tester.pumpWidget(ChromaKalimbaApp(capture: mic));
    expect(find.text(micExplanation), findsOneWidget);
    expect(find.text('Allow microphone'), findsOneWidget);
    expect(mic.permissionRequests, 0);
  });

  testWidgets('tapping Allow starts listening and shows the level', (
    tester,
  ) async {
    final mic = FakeAudioCapture();
    final c = CaptureController(mic);
    await tester.pumpWidget(MaterialApp(home: MicCheckScreen(controller: c)));
    await tester.tap(find.text('Allow microphone'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Listening'), findsOneWidget);
    expect(find.byKey(const Key('levelReadout')), findsOneWidget);

    mic.emit(List.filled(1024, 0.5));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Level 9'), findsOneWidget);
  });

  testWidgets('denied permission explains how to fix it', (tester) async {
    final c = CaptureController(FakeAudioCapture(allow: false));
    await tester.pumpWidget(MaterialApp(home: MicCheckScreen(controller: c)));
    await tester.tap(find.text('Allow microphone'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Microphone is off'), findsOneWidget);
    expect(find.textContaining('Settings'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
