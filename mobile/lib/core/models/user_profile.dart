import 'package:flutter/foundation.dart';

/// A Nutrivoya user profile.
///
/// Mirrors the `profiles` table in Supabase. The `id` matches the Supabase
/// auth user id.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    this.email,
    this.avatarUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String displayName;
  final String? email;
  final String? avatarUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? '',
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'email': email,
    'avatar_url': avatarUrl,
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? avatarUrl,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convenience for greeting the user by first name.
  String get firstName => displayName.split(' ').firstOrNull ?? displayName;

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          id == other.id &&
          displayName == other.displayName;

  @override
  int get hashCode => Object.hash(id, displayName);
}
