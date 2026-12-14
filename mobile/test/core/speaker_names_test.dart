import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/speaker_names.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TranscriptSegment line({
    required String id,
    required String speakerId,
    required String label,
    required String text,
    int startMs = 0,
    int endMs = 4000,
  }) {
    return TranscriptSegment(
      id: id,
      meetingId: 'm1',
      speakerId: speakerId,
      speakerLabel: label,
      text: text,
      startMs: startMs,
      endMs: endMs,
    );
  }

  CapturedMeeting sample(
    List<TranscriptSegment> transcript, {
    String id = 'm1',
  }) {
    return CapturedMeeting(
      id: id,
      title: 'Design review',
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 14, 15),
      duration: const Duration(minutes: 12),
      audioPath: '/recordings/$id.m4a',
      notes: MeetingNotes(id: '$id-notes', meetingId: id),
      transcript: transcript,
    );
  }

  test('renaming a speaker updates every segment with that id', () {
    final meeting = sample([
      line(
        id: 'a',
        speakerId: 'spk-2',
        label: 'Speaker 2',
        text: 'Send the deck.',
      ),
      line(
        id: 'b',
        speakerId: 'spk-1',
        label: 'Speaker 1',
        text: 'I will review it.',
      ),
      line(
        id: 'c',
        speakerId: 'spk-2',
        label: 'Speaker 2',
        text: 'Friday is the date.',
        startMs: 9000,
      ),
    ]);

    final renamed = renameSpeakerSegments(
      meeting.transcript,
      'spk-2',
      'Chioma',
    );

    expect(renamed.map((segment) => segment.speakerLabel), [
      'Chioma',
      'Speaker 1',
      'Chioma',
    ]);
    expect(renamed.map((segment) => segment.speakerId), [
      'spk-2',
      'spk-1',
      'spk-2',
    ]);
    expect(renamed[2].text, 'Friday is the date.');

    final hits = askMeetings([
      meeting.copyWith(transcript: renamed),
    ], 'Friday date');
    expect(hits.single.source, 'Chioma');
    expect(hits.single.quote, contains('Friday'));
  });

  test('a later meeting uses the name only for the same speaker id', () {
    const names = {'spk-2': 'Chioma'};
    final same = applySpeakerNames(
      sample([
        line(
          id: 'a',
          speakerId: 'spk-2',
          label: 'Speaker 2',
          text: 'My name is not in this line.',
        ),
      ], id: 'later'),
      names,
    );
    final other = applySpeakerNames(
      sample([
        line(
          id: 'b',
          speakerId: 'spk-9',
          label: 'Speaker 2',
          text: 'Chioma said the date is Friday.',
        ),
      ], id: 'other'),
      names,
    );

    expect(same.transcript.single.speakerLabel, 'Chioma');
    expect(other.transcript.single.speakerLabel, 'Speaker 2');
  });

  test('a speaker clip is a range in the file we kept', () {
    final meeting = sample([
      line(
        id: 'a',
        speakerId: 'spk-2',
        label: 'Speaker 2',
        text: 'Hello.',
        startMs: 12000,
        endMs: 40000,
      ),
    ]);
    final clip = clipForSpeaker(
      audioPath: meeting.audioPath,
      segments: meeting.transcript,
    );
    expect(clip, isNotNull);
    expect(clip!.audioPath, '/recordings/m1.m4a');
    expect(clip.startMs, 12000);
    expect(clip.endMs, 20000);
    expect(
      clipForSpeaker(
        audioPath: 'https://example.com/clip.m4a',
        segments: meeting.transcript,
      ),
      isNull,
    );
  });

  test('the device remembers a speaker id and Ask shows that name', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('nimiteim-speakers');
    final path = '${dir.path}/meetings.db';
    final first = SqliteMeetingStore(path);
    final memory = MeetingMemoryController(first);
    await memory.ready;
    await memory.add(
      sample([
        line(
          id: 'a',
          speakerId: 'spk-2',
          label: 'Speaker 2',
          text: 'Send the deck Friday.',
        ),
        line(
          id: 'b',
          speakerId: 'spk-2',
          label: 'Speaker 2',
          text: 'And the notes.',
        ),
        line(
          id: 'c',
          speakerId: 'spk-1',
          label: 'Speaker 1',
          text: 'I can do that.',
        ),
      ]),
    );

    final renamed = await memory.renameSpeaker(
      meetingId: 'm1',
      speakerKey: 'spk-2',
      name: 'Chioma',
    );
    expect(renamed!.transcript.map((segment) => segment.speakerLabel), [
      'Chioma',
      'Chioma',
      'Speaker 1',
    ]);
    expect(askMeetings(memory.state, 'deck Friday').single.source, 'Chioma');
    await first.close();

    final reopened = SqliteMeetingStore(path);
    final again = MeetingMemoryController(reopened);
    await again.ready;
    expect(again.state.single.transcript.first.speakerLabel, 'Chioma');
    await again.add(
      sample([
        line(
          id: 'next',
          speakerId: 'spk-2',
          label: 'Speaker 2',
          text: 'The deck is ready.',
        ),
      ], id: 'm2'),
    );
    expect(again.byId('m2')!.transcript.single.speakerLabel, 'Chioma');
    await again.add(
      sample([
        line(
          id: 'other',
          speakerId: 'spk-9',
          label: 'Speaker 2',
          text: 'Chioma already sent the deck.',
        ),
      ], id: 'm3'),
    );
    expect(again.byId('m3')!.transcript.single.speakerLabel, 'Speaker 2');
    await reopened.close();
    await dir.delete(recursive: true);
  });
}
