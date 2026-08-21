import 'package:flutter/foundation.dart';

/// A participant in a Nutrivoya meeting.
///
/// Mirrors the `meeting_participants` table. For non-account participants
/// (e.g. guests in a conference), [userId] may be null.
@immutable
class MeetingParticipant {
  const MeetingParticipant({
    required this.id,
    required this.meetingId,
    required this.displayName,
    this.userId,
    this.avatarUrl,
    this.livekitIdentity,
    this.createdAt,
  });

  final String id;
  final String meetingId;
  final String displayName;
  final String? userId;
  final String? avatarUrl;
  final String? livekitIdentity;
  final DateTime? createdAt;

  factory MeetingParticipant.fromJson(Map<String, dynamic> json) {
    return MeetingParticipant(
      id: json['id'] as String,
      meetingId: (json['meeting_id'] as String?) ?? '',
      displayName: (json['display_name'] as String?) ?? '',
      userId: json['user_id'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      livekitIdentity: json['livekit_identity'] as String?,
      createdAt: _parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meeting_id': meetingId,
    'display_name': displayName,
    'user_id': userId,
    'avatar_url': avatarUrl,
    'livekit_identity': livekitIdentity,
    'created_at': createdAt?.toIso8601String(),
  };

  MeetingParticipant copyWith({String? displayName, String? avatarUrl}) {
    return MeetingParticipant(
      id: id,
      meetingId: meetingId,
      displayName: displayName ?? this.displayName,
      userId: userId,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      livekitIdentity: livekitIdentity,
      createdAt: createdAt,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MeetingParticipant && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
