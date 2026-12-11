import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/meeting_brief.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('a saved meeting reloads from the same file', () async {
    final dir = await Directory.systemTemp.createTemp('nimiteim-store');
    final path = '${dir.path}/meetings.db';
    final meeting = _meeting();

    final first = SqliteMeetingStore(path);
    await first.save(meeting);
    await first.close();

    final second = SqliteMeetingStore(path);
    final loaded = await second.load();
    await second.close();

    expect(loaded.single.id, meeting.id);
    expect(loaded.single.title, meeting.title);
    expect(loaded.single.template, meeting.template);
    expect(loaded.single.notes.keyDecisions, meeting.notes.keyDecisions);
    expect(
      loaded.single.actions.single.description,
      meeting.actions.single.description,
    );
    expect(loaded.single.audioPath, meeting.audioPath);
    expect(
      loaded.single.transcript.single.text,
      meeting.transcript.single.text,
    );

    expect(
      buildMeetingBrief(loaded).openActions,
      buildMeetingBrief([meeting]).openActions,
    );
    expect(
      buildMeetingBrief(loaded).recentDecisions,
      buildMeetingBrief([meeting]).recentDecisions,
    );
    final reloadedHits = askMeetings(loaded, 'Friday proposal');
    final originalHits = askMeetings([meeting], 'Friday proposal');
    expect(reloadedHits, isNotEmpty);
    expect(
      [
        for (final hit in reloadedHits)
          (hit.quote, hit.source, hit.meetingTitle),
      ],
      [
        for (final hit in originalHits)
          (hit.quote, hit.source, hit.meetingTitle),
      ],
    );

    await dir.delete(recursive: true);
  });

  test('deleting a meeting removes the row and the audio file', () async {
    final dir = await Directory.systemTemp.createTemp('nimiteim-delete');
    final database = SqliteMeetingStore('${dir.path}/meetings.db');
    String? deleted;
    final memory = MeetingMemoryController(
      database,
      deleteAudio: (path) async {
        deleted = path;
      },
    );
    await memory.add(_meeting());
    await memory.delete('local-1');

    expect(memory.state, isEmpty);
    expect(deleted, '/tmp/nimiteim-test.m4a');
    await database.close();

    final reopened = SqliteMeetingStore('${dir.path}/meetings.db');
    expect(await reopened.load(), isEmpty);
    await reopened.close();
    await dir.delete(recursive: true);
  });
}

CapturedMeeting _meeting() {
  return CapturedMeeting(
    id: 'local-1',
    title: 'Client call',
    template: NoteTemplate.client,
    capturedAt: DateTime.utc(2026, 3, 1, 9),
    duration: const Duration(minutes: 12),
    audioPath: '/tmp/nimiteim-test.m4a',
    notes: const MeetingNotes(
      id: 'local-1-notes',
      meetingId: 'local-1',
      summary: 'The client wants a Friday launch.',
      keyDecisions: ['Launch on Friday'],
      topics: ['Client call'],
    ),
    transcript: const [
      TranscriptSegment(
        id: 's1',
        meetingId: 'local-1',
        speakerLabel: 'Ada',
        text: 'We should ship the proposal on Friday.',
      ),
    ],
    actions: const [
      ActionItem(
        id: 'a1',
        meetingId: 'local-1',
        description: 'Send the revised scope',
      ),
    ],
  );
}
