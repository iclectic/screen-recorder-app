import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/note_template.dart';
import '../../../core/models/action_item.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/meeting_notes.dart';
import '../../../core/models/transcript_segment.dart';

/// Meetings kept on this device.
///
/// Widgets never see this. [MeetingMemoryController] is the only caller.
abstract class MeetingStore {
  Future<List<CapturedMeeting>> load();
  Future<void> save(CapturedMeeting meeting);
  Future<void> delete(String id);
  Future<Map<String, String>> speakerNames();
  Future<void> rememberSpeaker(String speakerId, String name);
  Future<void> close();
}

/// In-memory store for tests and for a process that could not open SQLite.
class MemoryMeetingStore implements MeetingStore {
  final List<CapturedMeeting> _meetings = [];
  final Map<String, String> _speakerNames = {};

  @override
  Future<List<CapturedMeeting>> load() async => List.unmodifiable(_meetings);

  @override
  Future<void> save(CapturedMeeting meeting) async {
    _meetings.removeWhere((item) => item.id == meeting.id);
    _meetings.insert(0, meeting);
  }

  @override
  Future<void> delete(String id) async {
    _meetings.removeWhere((item) => item.id == id);
  }

  @override
  Future<Map<String, String>> speakerNames() async =>
      Map.unmodifiable(_speakerNames);

  @override
  Future<void> rememberSpeaker(String speakerId, String name) async {
    final id = speakerId.trim();
    final trimmed = name.trim();
    if (id.isEmpty || trimmed.isEmpty) return;
    _speakerNames[id] = trimmed;
  }

  @override
  Future<void> close() async {}
}

/// SQLite file. A new instance opened on the same path sees what the last
/// instance saved, including after the process has died.
class SqliteMeetingStore implements MeetingStore {
  SqliteMeetingStore(this.databasePath);

  final String databasePath;
  Database? _database;

  Future<Database> _open() async {
    final existing = _database;
    if (existing != null) return existing;
    final opened = await openDatabase(
      databasePath,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE meetings (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            template TEXT NOT NULL,
            captured_at TEXT NOT NULL,
            duration_ms INTEGER NOT NULL,
            audio_path TEXT,
            summary TEXT,
            key_points TEXT NOT NULL,
            key_decisions TEXT NOT NULL,
            topics TEXT NOT NULL,
            transcript TEXT NOT NULL,
            actions TEXT NOT NULL,
            transcript_notice TEXT
          )
        ''');
        await _createSpeakerNames(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE meetings ADD COLUMN transcript_notice TEXT',
          );
        }
        if (oldVersion < 3) await _createSpeakerNames(db);
      },
    );
    _database = opened;
    return opened;
  }

  @override
  Future<List<CapturedMeeting>> load() async {
    final db = await _open();
    final rows = await db.query(
      'meetings',
      orderBy: 'captured_at DESC, id DESC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> save(CapturedMeeting meeting) async {
    final db = await _open();
    await db.insert(
      'meetings',
      _toRow(meeting),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete(String id) async {
    final db = await _open();
    await db.delete('meetings', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Map<String, String>> speakerNames() async {
    final db = await _open();
    final rows = await db.query('speaker_names');
    return {
      for (final row in rows)
        row['speaker_id']! as String: row['name']! as String,
    };
  }

  @override
  Future<void> rememberSpeaker(String speakerId, String name) async {
    final id = speakerId.trim();
    final trimmed = name.trim();
    if (id.isEmpty || trimmed.isEmpty) return;
    final db = await _open();
    await db.insert('speaker_names', {
      'speaker_id': id,
      'name': trimmed,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}

Future<void> _createSpeakerNames(Database db) {
  return db.execute('''
    CREATE TABLE IF NOT EXISTS speaker_names (
      speaker_id TEXT PRIMARY KEY,
      name TEXT NOT NULL
    )
  ''');
}

Map<String, Object?> _toRow(CapturedMeeting meeting) {
  return {
    'id': meeting.id,
    'title': meeting.title,
    'template': meeting.template.name,
    'captured_at': meeting.capturedAt.toIso8601String(),
    'duration_ms': meeting.duration.inMilliseconds,
    'audio_path': meeting.audioPath,
    'transcript_notice': meeting.transcriptNotice,
    'summary': meeting.notes.summary,
    'key_points': jsonEncode(meeting.notes.keyPoints),
    'key_decisions': jsonEncode(meeting.notes.keyDecisions),
    'topics': jsonEncode(meeting.notes.topics),
    'transcript': jsonEncode([
      for (final segment in meeting.transcript)
        {
          'id': segment.id,
          'speaker_id': segment.speakerId,
          'speaker_label': segment.speakerLabel,
          'text': segment.text,
          'start_ms': segment.startMs,
          'end_ms': segment.endMs,
        },
    ]),
    'actions': jsonEncode([
      for (final action in meeting.actions)
        {
          'id': action.id,
          'description': action.description,
          'status': action.status.wireName,
          'assignee_name': action.assigneeName,
        },
    ]),
  };
}

CapturedMeeting _fromRow(Map<String, Object?> row) {
  final id = row['id']! as String;
  final transcript = _objectList(row['transcript']);
  final actions = _objectList(row['actions']);
  return CapturedMeeting(
    id: id,
    title: row['title']! as String,
    template: NoteTemplate.values.byName(row['template']! as String),
    capturedAt: DateTime.parse(row['captured_at']! as String),
    duration: Duration(milliseconds: row['duration_ms']! as int),
    audioPath: row['audio_path'] as String?,
    transcriptNotice: row['transcript_notice'] as String?,
    notes: MeetingNotes(
      id: '$id-notes',
      meetingId: id,
      summary: row['summary'] as String?,
      keyPoints: _stringList(row['key_points']),
      keyDecisions: _stringList(row['key_decisions']),
      topics: _stringList(row['topics']),
    ),
    transcript: [
      for (final segment in transcript)
        TranscriptSegment(
          id: segment['id']! as String,
          meetingId: id,
          speakerId: segment['speaker_id'] as String?,
          speakerLabel: segment['speaker_label'] as String?,
          text: segment['text']! as String,
          startMs: segment['start_ms'] as int?,
          endMs: segment['end_ms'] as int?,
        ),
    ],
    actions: [
      for (final action in actions)
        ActionItem(
          id: action['id']! as String,
          meetingId: id,
          description: action['description']! as String,
          status: ActionItemStatus.fromString(action['status'] as String?),
          assigneeName: action['assignee_name'] as String?,
        ),
    ],
  );
}

List<String> _stringList(Object? raw) {
  if (raw is! String || raw.isEmpty) return const [];
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  return decoded.map((item) => item.toString()).toList();
}

List<Map<String, Object?>> _objectList(Object? raw) {
  if (raw is! String || raw.isEmpty) return const [];
  final decoded = jsonDecode(raw);
  if (decoded is! List) return const [];
  return [
    for (final item in decoded)
      if (item is Map) Map<String, Object?>.from(item),
  ];
}
