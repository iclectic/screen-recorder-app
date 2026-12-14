import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../models/action_item.dart';
import '../models/enums.dart';
import '../models/meeting_notes.dart';
import '../models/transcript_segment.dart';
import 'captured_meeting.dart';
import 'note_template.dart';

/// PBKDF2-HMAC-SHA256 rounds for a sync passphrase. Tests pass a smaller count.
const syncKdfIterations = 210000;

const syncKdfName = 'pbkdf2-sha256';

/// The passphrase does not open this locked note.
class SyncPassphraseException implements Exception {
  const SyncPassphraseException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// A kept note after it has been locked. The box holds no readable text.
class SealedNote {
  const SealedNote({
    required this.meetingId,
    required this.revision,
    required this.kdf,
    required this.iterations,
    required this.salt,
    required this.box,
  });

  final String meetingId;
  final int revision;
  final String kdf;
  final int iterations;
  final String salt;
  final String box;

  Map<String, Object> toJson() => {
    'meetingId': meetingId,
    'revision': revision,
    'kdf': kdf,
    'iterations': iterations,
    'salt': salt,
    'box': box,
  };
}

/// Columns the server is allowed to store. Title, summary, and transcript are absent.
Map<String, Object> sealedNoteRow({
  required String userId,
  required SealedNote note,
}) {
  return {
    'user_id': userId,
    'meeting_id': note.meetingId,
    'revision': note.revision,
    'kdf': note.kdf,
    'iterations': note.iterations,
    'salt': note.salt,
    'box': note.box,
  };
}

/// JSON that may leave the device, once it is locked. The audio path stays behind.
Map<String, Object?> meetingSyncJson(CapturedMeeting meeting) {
  return {
    'v': 1,
    'id': meeting.id,
    'title': meeting.title,
    'template': meeting.template.name,
    'capturedAt': meeting.capturedAt.toUtc().toIso8601String(),
    'durationMs': meeting.duration.inMilliseconds,
    'summary': meeting.notes.summary ?? '',
    'decisions': meeting.notes.keyDecisions,
    'points': meeting.notes.keyPoints,
    'actions': [
      for (final action in meeting.actions)
        {
          'id': action.id,
          'description': action.description,
          'status': action.status.wireName,
        },
    ],
    'transcript': [
      for (final line in meeting.transcript)
        {
          'id': line.id,
          'speakerLabel': line.speakerLabel,
          'text': line.text,
          'startMs': line.startMs,
        },
    ],
    'transcriptNotice': meeting.transcriptNotice,
  };
}

Future<SealedNote> sealMeeting(
  CapturedMeeting meeting, {
  required String passphrase,
  List<int>? salt,
  List<int>? nonce,
  int iterations = syncKdfIterations,
  int revision = 1,
}) async {
  final box = await sealPlaintext(
    plaintext: jsonEncode(meetingSyncJson(meeting)),
    passphrase: passphrase,
    salt: salt ?? _randomBytes(16),
    nonce: nonce ?? _randomBytes(12),
    iterations: iterations,
  );
  return SealedNote(
    meetingId: meeting.id,
    revision: revision,
    kdf: syncKdfName,
    iterations: iterations,
    salt: base64Encode(box.salt),
    box: base64Encode(box.packed),
  );
}

Future<List<SealedNote>> sealMeetings(
  List<CapturedMeeting> meetings, {
  required String passphrase,
  int iterations = syncKdfIterations,
}) async {
  return [
    for (final meeting in meetings)
      await sealMeeting(
        meeting,
        passphrase: passphrase,
        iterations: iterations,
      ),
  ];
}

Future<CapturedMeeting> openSealedNote(
  SealedNote note, {
  required String passphrase,
}) async {
  final plaintext = await openPlaintext(
    packed: base64Decode(note.box),
    passphrase: passphrase,
    salt: base64Decode(note.salt),
    iterations: note.iterations,
  );
  final decoded = jsonDecode(plaintext);
  if (decoded is! Map) {
    throw const SyncPassphraseException(
      'That passphrase does not open this note.',
    );
  }
  return meetingFromSyncJson(decoded.cast<String, Object?>());
}

/// Same id and same text stay one note. A different text is kept beside it.
List<CapturedMeeting> mergeSyncedMeetings(
  List<CapturedMeeting> local,
  List<CapturedMeeting> incoming,
) {
  final result = [...local];
  for (final remote in incoming) {
    final existing = result.cast<CapturedMeeting?>().firstWhere(
      (meeting) => meeting?.id == remote.id,
      orElse: () => null,
    );
    if (existing == null) {
      result.add(remote);
      continue;
    }
    if (jsonEncode(meetingSyncJson(existing)) ==
        jsonEncode(meetingSyncJson(remote))) {
      continue;
    }
    final copy = _copyWithId(remote, _unusedCopyId(result, remote.id));
    result.add(copy);
  }
  return result;
}

Future<({List<int> salt, List<int> packed})> sealPlaintext({
  required String plaintext,
  required String passphrase,
  required List<int> salt,
  required List<int> nonce,
  int iterations = syncKdfIterations,
}) async {
  final key = await _deriveKey(passphrase, salt, iterations);
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plaintext),
    secretKey: key,
    nonce: nonce,
  );
  return (salt: salt, packed: box.concatenation());
}

Future<String> openPlaintext({
  required List<int> packed,
  required String passphrase,
  required List<int> salt,
  required int iterations,
}) async {
  if (packed.length < 12 + 16) {
    throw const SyncPassphraseException(
      'That passphrase does not open this note.',
    );
  }
  final key = await _deriveKey(passphrase, salt, iterations);
  final secretBox = SecretBox.fromConcatenation(
    packed,
    nonceLength: 12,
    macLength: 16,
  );
  try {
    final clear = await AesGcm.with256bits().decrypt(secretBox, secretKey: key);
    return utf8.decode(clear);
  } on SecretBoxAuthenticationError {
    throw const SyncPassphraseException(
      'That passphrase does not open this note.',
    );
  }
}

Future<SecretKey> _deriveKey(
  String passphrase,
  List<int> salt,
  int iterations,
) {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  );
  return pbkdf2.deriveKeyFromPassword(password: passphrase, nonce: salt);
}

CapturedMeeting meetingFromSyncJson(Map<String, Object?> json) {
  final id = (json['id'] as String?) ?? '';
  final actions = _actions(json['actions'], id);
  final transcript = _transcript(json['transcript'], id);
  return CapturedMeeting(
    id: id,
    title: (json['title'] as String?) ?? '',
    template: _template(json['template'] as String?),
    capturedAt:
        DateTime.tryParse((json['capturedAt'] as String?) ?? '') ??
        DateTime.utc(1970),
    duration: Duration(
      milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0,
    ),
    notes: MeetingNotes(
      id: '$id-notes',
      meetingId: id,
      summary: json['summary'] as String?,
      keyPoints: _strings(json['points']),
      keyDecisions: _strings(json['decisions']),
    ),
    transcript: transcript,
    actions: actions,
    transcriptNotice: json['transcriptNotice'] as String?,
  );
}

NoteTemplate _template(String? name) {
  for (final template in NoteTemplate.values) {
    if (template.name == name) return template;
  }
  return NoteTemplate.general;
}

List<String> _strings(Object? value) {
  if (value is! List) return const [];
  return [for (final item in value) item.toString()];
}

List<ActionItem> _actions(Object? value, String meetingId) {
  if (value is! List) return const [];
  final actions = <ActionItem>[];
  for (var index = 0; index < value.length; index++) {
    final item = value[index];
    if (item is Map) {
      final description = (item['description'] as String?) ?? '';
      actions.add(
        ActionItem(
          id: (item['id'] as String?) ?? '$meetingId-action-${index + 1}',
          meetingId: meetingId,
          description: description,
          status: ActionItemStatus.fromString(item['status'] as String?),
        ),
      );
    } else if (item is String && item.isNotEmpty) {
      actions.add(
        ActionItem(
          id: '$meetingId-action-${index + 1}',
          meetingId: meetingId,
          description: item,
        ),
      );
    }
  }
  return actions;
}

List<TranscriptSegment> _transcript(Object? value, String meetingId) {
  if (value is! List) return const [];
  final lines = <TranscriptSegment>[];
  for (var index = 0; index < value.length; index++) {
    final item = value[index];
    if (item is! Map) continue;
    lines.add(
      TranscriptSegment(
        id: (item['id'] as String?) ?? '$meetingId-line-${index + 1}',
        meetingId: meetingId,
        speakerLabel: item['speakerLabel'] as String?,
        text: (item['text'] as String?) ?? '',
        startMs: (item['startMs'] as num?)?.toInt(),
      ),
    );
  }
  return lines;
}

CapturedMeeting _copyWithId(CapturedMeeting meeting, String id) {
  return CapturedMeeting(
    id: id,
    title: meeting.title,
    template: meeting.template,
    capturedAt: meeting.capturedAt,
    duration: meeting.duration,
    notes: MeetingNotes(
      id: meeting.notes.id,
      meetingId: id,
      summary: meeting.notes.summary,
      keyPoints: meeting.notes.keyPoints,
      keyDecisions: meeting.notes.keyDecisions,
      topics: meeting.notes.topics,
    ),
    transcript: [
      for (final line in meeting.transcript)
        TranscriptSegment(
          id: line.id,
          meetingId: id,
          participantId: line.participantId,
          speakerId: line.speakerId,
          speakerLabel: line.speakerLabel,
          startMs: line.startMs,
          endMs: line.endMs,
          text: line.text,
        ),
    ],
    actions: [
      for (final action in meeting.actions)
        ActionItem(
          id: action.id,
          meetingId: id,
          description: action.description,
          assigneeId: action.assigneeId,
          assigneeName: action.assigneeName,
          dueAt: action.dueAt,
          status: action.status,
        ),
    ],
    transcriptNotice: meeting.transcriptNotice,
  );
}

String _unusedCopyId(List<CapturedMeeting> meetings, String id) {
  final taken = {for (final meeting in meetings) meeting.id};
  var n = 1;
  while (true) {
    final copyId = n == 1 ? '$id-other-device' : '$id-other-device-$n';
    if (!taken.contains(copyId)) return copyId;
    n++;
  }
}

List<int> _randomBytes(int length) {
  final random = Random.secure();
  return [for (var i = 0; i < length; i++) random.nextInt(256)];
}
