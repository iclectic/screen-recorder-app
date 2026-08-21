import 'package:flutter/foundation.dart';

/// AI-generated structured notes for a meeting.
///
/// Mirrors the `meeting_notes` table. Lists are stored as JSON-compatible
/// arrays rather than a single giant blob.
@immutable
class MeetingNotes {
  const MeetingNotes({
    required this.id,
    required this.meetingId,
    this.summary,
    this.keyPoints = const [],
    this.keyDecisions = const [],
    this.topics = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String meetingId;
  final String? summary;
  final List<String> keyPoints;
  final List<String> keyDecisions;
  final List<String> topics;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory MeetingNotes.fromJson(Map<String, dynamic> json) {
    return MeetingNotes(
      id: json['id'] as String,
      meetingId: (json['meeting_id'] as String?) ?? '',
      summary: json['summary'] as String?,
      keyPoints: _toStringList(json['key_points']),
      keyDecisions: _toStringList(json['key_decisions']),
      topics: _toStringList(json['topics']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meeting_id': meetingId,
    'summary': summary,
    'key_points': keyPoints,
    'key_decisions': keyDecisions,
    'topics': topics,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  bool get isEmpty =>
      (summary == null || summary!.isEmpty) &&
      keyPoints.isEmpty &&
      keyDecisions.isEmpty &&
      topics.isEmpty;

  static List<String> _toStringList(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MeetingNotes && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
