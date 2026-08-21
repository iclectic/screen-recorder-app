import 'package:flutter/foundation.dart';

import 'enums.dart';

/// A recording asset attached to a meeting.
///
/// Mirrors the `recordings` table in Supabase.
@immutable
class Recording {
  const Recording({
    required this.id,
    required this.meetingId,
    required this.sourceType,
    this.storagePath,
    this.mimeType,
    this.durationMs,
    this.status,
    this.createdAt,
    this.uploadedAt,
  });

  final String id;
  final String meetingId;
  final RecordingSourceType sourceType;
  final String? storagePath;
  final String? mimeType;
  final int? durationMs;
  final String? status;
  final DateTime? createdAt;
  final DateTime? uploadedAt;

  factory Recording.fromJson(Map<String, dynamic> json) {
    return Recording(
      id: json['id'] as String,
      meetingId: (json['meeting_id'] as String?) ?? '',
      sourceType: RecordingSourceType.fromString(
        json['source_type'] as String?,
      ),
      storagePath: json['storage_path'] as String?,
      mimeType: json['mime_type'] as String?,
      durationMs: json['duration_ms'] as int?,
      status: json['status'] as String?,
      createdAt: _parseDate(json['created_at']),
      uploadedAt: _parseDate(json['uploaded_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meeting_id': meetingId,
    'source_type': sourceType.wireName,
    'storage_path': storagePath,
    'mime_type': mimeType,
    'duration_ms': durationMs,
    'status': status,
    'created_at': createdAt?.toIso8601String(),
    'uploaded_at': uploadedAt?.toIso8601String(),
  };

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Recording && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
