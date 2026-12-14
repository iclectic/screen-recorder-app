import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_seal.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/auth/data/auth_repository.dart';

void main() {
  const passphrase = 'correct horse';
  final salt = '0123456789abcdef'.codeUnits;
  final nonce = 'abcdef012345'.codeUnits;

  test('the locked box matches the desktop and hides the words', () async {
    const plaintext =
        '{"v":1,"id":"m1","title":"Design review","secret":"swordfish-decision"}';
    final sealed = await sealPlaintext(
      plaintext: plaintext,
      passphrase: passphrase,
      salt: salt,
      nonce: nonce,
      iterations: 1000,
    );
    final box = base64Encode(sealed.packed);
    expect(
      box,
      'YWJjZGVmMDEyMzQ1We/FJwirQsZe4mM9SajY3a20iJkHs31QbTFKYhhLszYlqqQNwWoqJKMVteEhaXGjbk31Igg5Fjl6pdlRyi3r9zkRA+AnCXv7kRzol0miwaRQwcTBSgnX',
    );
    expect(box.contains('swordfish'), isFalse);
    expect(
      await openPlaintext(
        packed: sealed.packed,
        passphrase: passphrase,
        salt: salt,
        iterations: 1000,
      ),
      plaintext,
    );
    expect(
      () => openPlaintext(
        packed: sealed.packed,
        passphrase: 'wrong horse',
        salt: salt,
        iterations: 1000,
      ),
      throwsA(isA<SyncPassphraseException>()),
    );
  });

  test(
    'a sealed meeting row omits the title, the transcript, and the audio path',
    () async {
      final meeting = CapturedMeeting(
        id: 'm1',
        title: 'Pricing call',
        template: NoteTemplate.client,
        capturedAt: DateTime.utc(2026, 12, 14, 15),
        duration: const Duration(minutes: 1),
        audioPath: '/data/secret-pricing.m4a',
        notes: const MeetingNotes(
          id: 'm1-notes',
          meetingId: 'm1',
          summary: 'They asked for the December price.',
          keyDecisions: ['Hold the price'],
        ),
        transcript: const [
          TranscriptSegment(
            id: 'm1-line-1',
            meetingId: 'm1',
            text: 'December price',
            speakerLabel: 'Speaker',
            startMs: 0,
          ),
        ],
        actions: const [
          ActionItem(id: 'a1', meetingId: 'm1', description: 'Send the note'),
        ],
      );
      final note = await sealMeeting(
        meeting,
        passphrase: passphrase,
        salt: salt,
        nonce: nonce,
        iterations: 1000,
      );
      final row = sealedNoteRow(userId: 'user-1', note: note);
      final encoded = jsonEncode(row);
      expect(encoded.contains('Pricing call'), isFalse);
      expect(encoded.contains('December price'), isFalse);
      expect(encoded.contains('secret-pricing'), isFalse);
      expect(encoded.contains(passphrase), isFalse);
      expect(row.keys, isNot(contains('title')));
      expect(row.keys, isNot(contains('summary')));

      final opened = await openSealedNote(note, passphrase: passphrase);
      expect(opened.title, 'Pricing call');
      expect(opened.audioPath, isNull);
      expect(opened.notes.summary, 'They asked for the December price.');
      expect(opened.actions.single.description, 'Send the note');
      expect(opened.transcript.single.text, 'December price');
    },
  );

  test(
    'a different copy from another device is kept beside the local note',
    () {
      final local = _meeting('m1', 'Hold the price');
      final same = _meeting('m1', 'Hold the price');
      final changed = _meeting('m1', 'Cut the price');
      expect(mergeSyncedMeetings([local], [same]), hasLength(1));
      final merged = mergeSyncedMeetings([local], [changed]);
      expect(merged, hasLength(2));
      expect(merged.last.id, 'm1-other-device');
      expect(merged.last.notes.summary, 'Cut the price');
    },
  );

  test('provider sign-in does nothing when the project keys are missing', () {
    final blocked = blockedProviderSignIn(
      configured: false,
      provider: AccountProvider.google,
    );
    expect(blocked?.error, contains('not configured'));
    expect(
      blockedProviderSignIn(configured: true, provider: AccountProvider.google),
      isNull,
    );
  });
}

CapturedMeeting _meeting(String id, String summary) {
  return CapturedMeeting(
    id: id,
    title: 'Pricing call',
    template: NoteTemplate.client,
    capturedAt: DateTime.utc(2026, 12, 14, 15),
    duration: const Duration(minutes: 1),
    notes: MeetingNotes(id: '$id-notes', meetingId: id, summary: summary),
  );
}
