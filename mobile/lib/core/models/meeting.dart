import 'package:flutter/foundation.dart';

import 'enums.dart';

// Re-export enums so callers importing this model also get MeetingType and
// MeetingStatus without a separate import.
export 'enums.dart';

/// A Nutrivoya meeting — a single captured conversation or conference.
///
/// Mirrors the `meetings` table in Supabase. The mobile app initially creates
/// [MeetingType.inPerson], [MeetingType.conference], and [MeetingType.voiceMemo]
/// meetings; [MeetingType.desktopCapture] is produced by the desktop client.
@immutable
class Meeting {
  const Meeting({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.type,
    required this.status,
    this.startedAt,
    this.endedAt,
    this.createdAt,
    this.updatedAt,
    this.durationMs,
    this.actionItemCount,
  });

  final String id;
  final String ownerId;
  final String title;
  final MeetingType type;
  final MeetingStatus status;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Duration of the recording in milliseconds, when known.
  final int? durationMs;

  /// Optional cached count of action items, for list display.
  final int? actionItemCount;

  factory Meeting.fromJson(Map<String, dynamic> json) {
    return Meeting(
      id: json['id'] as String,
      ownerId: (json['owner_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Untitled meeting',
      type: MeetingType.fromString(json['type'] as String?),
      status: MeetingStatus.fromString(json['status'] as String?),
      startedAt: _parseDate(json['started_at']),
      endedAt: _parseDate(json['ended_at']),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      durationMs: json['duration_ms'] as int?,
      actionItemCount: json['action_item_count'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'owner_id': ownerId,
    'title': title,
    'type': type.wireName,
    'status': status.wireName,
    'started_at': startedAt?.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'duration_ms': durationMs,
  };

  Meeting copyWith({
    String? title,
    MeetingStatus? status,
    DateTime? endedAt,
    DateTime? updatedAt,
    int? durationMs,
    int? actionItemCount,
  }) {
    return Meeting(
      id: id,
      ownerId: ownerId,
      title: title ?? this.title,
      type: type,
      status: status ?? this.status,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      durationMs: durationMs ?? this.durationMs,
      actionItemCount: actionItemCount ?? this.actionItemCount,
    );
  }

  /// Formatted duration like "42 min" or "1 h 12 min", or empty when unknown.
  String get formattedDuration {
    final ms = durationMs;
    if (ms == null || ms <= 0) return '';
    final minutes = (ms / 60000).round();
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return remaining == 0 ? '$hours h' : '$hours h $remaining min';
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Meeting &&
          id == other.id &&
          status == other.status &&
          title == other.title;

  @override
  int get hashCode => Object.hash(id, status, title);
}
