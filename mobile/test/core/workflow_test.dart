import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/workflow.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';

void main() {
  test('a workflow with no Run tap makes zero network calls', () {
    final meeting = CapturedMeeting(
      id: 'm1',
      title: 'Design review',
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 14, 15),
      duration: const Duration(minutes: 20),
      notes: const MeetingNotes(
        id: 'm1-notes',
        meetingId: 'm1',
        summary: 'We kept the pilot price.',
        keyDecisions: ['Price stays at the pilot rate'],
      ),
      actions: const [
        ActionItem(id: 'a1', meetingId: 'm1', description: 'Send the deck'),
      ],
    );
    var networkCalls = 0;
    final preview = previewWorkflow(meeting, network: () => networkCalls++);
    expect(networkCalls, 0);
    expect(preview.steps.map((step) => step.title), [
      'Draft the follow-up',
      'Create the tasks',
      'Write to a tool you connected',
    ]);
    expect(
      preview.steps.first.detail,
      contains('Price stays at the pilot rate'),
    );
    expect(preview.steps[1].detail, contains('Send the deck'));
    expect(preview.steps[2].detail, contains('Nothing is sent'));
  });
}
