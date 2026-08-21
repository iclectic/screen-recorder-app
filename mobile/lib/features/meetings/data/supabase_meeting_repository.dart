import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthState, AuthApiException;

import '../../../core/api/api_exception.dart';
import '../../../core/models/meeting.dart';
import 'meeting_repository.dart';

/// Supabase-backed implementation of [MeetingRepository].
///
/// Reads from / writes to the `meetings` table. Relies on Supabase Row Level
/// Security to scope rows to the authenticated user. No service-role key is
/// used.
class SupabaseMeetingRepository implements MeetingRepository {
  SupabaseMeetingRepository({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  static const _table = 'meetings';

  @override
  Future<List<Meeting>> listMeetings() async {
    try {
      final res = await _client
          .from(_table)
          .select()
          .order('created_at', ascending: false);
      final rows = res;
      return rows.map((row) => Meeting.fromJson(row)).toList();
    } catch (e) {
      throw mapMeetingError(e);
    }
  }

  @override
  Future<Meeting> getMeeting(String id) async {
    try {
      final row = await _client
          .from(_table)
          .select()
          .eq('id', id)
          .maybeSingle();
      if (row == null) {
        throw const NotFoundApiException('Meeting not found.');
      }
      return Meeting.fromJson(row);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw mapMeetingError(e);
    }
  }

  @override
  Future<Meeting> createMeeting({
    required String title,
    required MeetingType type,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const AuthApiException(
          'You must be signed in to create a meeting.',
        );
      }
      final row = await _client
          .from(_table)
          .insert({
            'owner_id': userId,
            'title': title,
            'type': type.wireName,
            'status': MeetingStatus.scheduled.wireName,
          })
          .select()
          .single();
      return Meeting.fromJson(row);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw mapMeetingError(e);
    }
  }

  @override
  Future<Meeting> updateMeeting(Meeting meeting) async {
    try {
      final row = await _client
          .from(_table)
          .update(meeting.toJson())
          .eq('id', meeting.id)
          .select()
          .single();
      return Meeting.fromJson(row);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw mapMeetingError(e);
    }
  }
}
