import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/action_item.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/core/models/meeting_notes.dart';
import 'package:nutrivoya/core/models/transcript_segment.dart';
import 'package:nutrivoya/core/models/user_profile.dart';

void main() {
  group('MeetingType', () {
    test('parses wire names and round-trips', () {
      for (final type in MeetingType.values) {
        expect(MeetingType.fromString(type.wireName), type);
      }
    });

    test('falls back to inPerson for unknown values', () {
      expect(MeetingType.fromString('unknown'), MeetingType.inPerson);
      expect(MeetingType.fromString(null), MeetingType.inPerson);
    });
  });

  group('MeetingStatus', () {
    test('parses wire names and round-trips', () {
      for (final status in MeetingStatus.values) {
        expect(MeetingStatus.fromString(status.wireName), status);
      }
    });

    test('isInProgress and isTerminal behave correctly', () {
      expect(MeetingStatus.recording.isInProgress, isTrue);
      expect(MeetingStatus.processing.isInProgress, isTrue);
      expect(MeetingStatus.completed.isInProgress, isFalse);
      expect(MeetingStatus.completed.isTerminal, isTrue);
      expect(MeetingStatus.failed.isTerminal, isTrue);
      expect(MeetingStatus.scheduled.isTerminal, isFalse);
    });
  });

  group('Meeting', () {
    test('parses from JSON with snake_case keys', () {
      final meeting = Meeting.fromJson({
        'id': 'm1',
        'owner_id': 'u1',
        'title': 'Product Review',
        'type': 'in_person',
        'status': 'completed',
        'duration_ms': 2520000,
        'created_at': '2026-08-21T10:00:00.000Z',
      });

      expect(meeting.id, 'm1');
      expect(meeting.ownerId, 'u1');
      expect(meeting.type, MeetingType.inPerson);
      expect(meeting.status, MeetingStatus.completed);
      expect(meeting.formattedDuration, '42 min');
    });

    test('formattedDuration handles hours and empty', () {
      final short = Meeting(
        id: 'a',
        ownerId: 'o',
        title: 't',
        type: MeetingType.voiceMemo,
        status: MeetingStatus.completed,
        durationMs: 30000,
      );
      expect(short.formattedDuration, '1 min');

      final long = Meeting(
        id: 'b',
        ownerId: 'o',
        title: 't',
        type: MeetingType.conference,
        status: MeetingStatus.completed,
        durationMs: 4320000,
      );
      expect(long.formattedDuration, '1 h 12 min');

      final none = Meeting(
        id: 'c',
        ownerId: 'o',
        title: 't',
        type: MeetingType.inPerson,
        status: MeetingStatus.scheduled,
      );
      expect(none.formattedDuration, '');
    });

    test('copyWith preserves identity and updates fields', () {
      final meeting = Meeting(
        id: 'm1',
        ownerId: 'u1',
        title: 'Title',
        type: MeetingType.inPerson,
        status: MeetingStatus.recording,
      );
      final updated = meeting.copyWith(status: MeetingStatus.completed);
      expect(updated.id, 'm1');
      expect(updated.title, 'Title');
      expect(updated.status, MeetingStatus.completed);
    });
  });

  group('UserProfile', () {
    test('firstName extracts first token', () {
      final user = UserProfile(id: 'u', displayName: 'James Smith');
      expect(user.firstName, 'James');
    });

    test('handles empty display name', () {
      final user = UserProfile(id: 'u', displayName: '');
      expect(user.firstName, '');
    });
  });

  group('TranscriptSegment', () {
    test('formattedStart formats mm:ss and h:mm:ss', () {
      final seg = TranscriptSegment(
        id: 's1',
        meetingId: 'm1',
        text: 'Hi',
        startMs: 68000,
      );
      expect(seg.formattedStart, '01:08');

      final long = TranscriptSegment(
        id: 's2',
        meetingId: 'm1',
        text: 'Hi',
        startMs: 3723000,
      );
      expect(long.formattedStart, '1:02:03');
    });
  });

  group('MeetingNotes', () {
    test('parses list fields from JSON', () {
      final notes = MeetingNotes.fromJson({
        'id': 'n1',
        'meeting_id': 'm1',
        'summary': 'We agreed to launch.',
        'key_points': ['A', 'B'],
        'key_decisions': ['Launch Sept 14'],
        'topics': ['launch'],
      });
      expect(notes.keyPoints, ['A', 'B']);
      expect(notes.keyDecisions, ['Launch Sept 14']);
      expect(notes.isEmpty, isFalse);
    });

    test('isEmpty when all fields blank', () {
      const notes = MeetingNotes(id: 'n', meetingId: 'm');
      expect(notes.isEmpty, isTrue);
    });
  });

  group('ActionItem', () {
    test('parses status and isCompleted', () {
      final open = ActionItem.fromJson({
        'id': 'a1',
        'meeting_id': 'm1',
        'description': 'Do thing',
        'status': 'open',
      });
      expect(open.status, ActionItemStatus.open);
      expect(open.isCompleted, isFalse);

      final done = open.copyWith(status: ActionItemStatus.completed);
      expect(done.isCompleted, isTrue);
      expect(done.id, 'a1');
    });
  });
}
