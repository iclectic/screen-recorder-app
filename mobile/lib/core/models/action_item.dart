import 'package:flutter/foundation.dart';

import 'enums.dart';

/// A single action item extracted from a meeting.
///
/// Mirrors the `action_items` table.
@immutable
class ActionItem {
  const ActionItem({
    required this.id,
    required this.meetingId,
    required this.description,
    this.assigneeId,
    this.assigneeName,
    this.dueAt,
    this.status = ActionItemStatus.open,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String meetingId;
  final String description;
  final String? assigneeId;
  final String? assigneeName;
  final DateTime? dueAt;
  final ActionItemStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ActionItem.fromJson(Map<String, dynamic> json) {
    return ActionItem(
      id: json['id'] as String,
      meetingId: (json['meeting_id'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      assigneeId: json['assignee_id'] as String?,
      assigneeName: json['assignee_name'] as String?,
      dueAt: _parseDate(json['due_at']),
      status: ActionItemStatus.fromString(json['status'] as String?),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meeting_id': meetingId,
    'description': description,
    'assignee_id': assigneeId,
    'assignee_name': assigneeName,
    'due_at': dueAt?.toIso8601String(),
    'status': status.wireName,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  ActionItem copyWith({
    ActionItemStatus? status,
    String? assigneeName,
    DateTime? updatedAt,
  }) {
    return ActionItem(
      id: id,
      meetingId: meetingId,
      description: description,
      assigneeId: assigneeId,
      assigneeName: assigneeName ?? this.assigneeName,
      dueAt: dueAt,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isCompleted => status == ActionItemStatus.completed;

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActionItem && id == other.id && status == other.status;

  @override
  int get hashCode => Object.hash(id, status);
}
