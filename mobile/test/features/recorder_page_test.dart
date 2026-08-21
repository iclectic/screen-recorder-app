import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/features/conference/presentation/create_conference_page.dart';
import 'package:nutrivoya/features/recorder/presentation/recorder_page.dart';

void main() {
  testWidgets('RecorderPage placeholder renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RecorderPage()));
    expect(find.text('Record Conversation'), findsWidgets);
    expect(find.text('Recorder coming soon'), findsOneWidget);
  });

  testWidgets('CreateConferencePage placeholder renders for new meeting', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreateConferencePage()));
    expect(find.text('Start Meeting'), findsWidgets);
    expect(find.text('Conferencing coming soon'), findsOneWidget);
  });

  testWidgets('CreateConferencePage placeholder renders for joining', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: CreateConferencePage(meetingId: 'm1')),
    );
    expect(find.text('Join Meeting'), findsWidgets);
    expect(find.text('Joining coming soon'), findsOneWidget);
  });
}
