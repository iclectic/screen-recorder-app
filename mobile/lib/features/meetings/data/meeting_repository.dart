import '../../../core/api/api_exception.dart';
import '../../../core/models/meeting.dart';

/// Abstract contract for reading and managing Nutrivoya meetings.
///
/// The mobile client talks to the backend/Supabase through this interface so
/// the data source can be swapped or mocked without touching UI or controllers.
abstract class MeetingRepository {
  /// Lists meetings owned by or shared with the current user, newest first.
  Future<List<Meeting>> listMeetings();

  /// Fetches a single meeting by id.
  Future<Meeting> getMeeting(String id);

  /// Creates a new meeting and returns the persisted record.
  Future<Meeting> createMeeting({
    required String title,
    required MeetingType type,
  });

  /// Updates a meeting's mutable fields (title, status, endedAt, etc.).
  Future<Meeting> updateMeeting(Meeting meeting);
}

/// Wraps repository errors in user-friendly [ApiException]s.
ApiException mapMeetingError(Object error) {
  final message = error.toString().toLowerCase();
  if (message.contains('not found') || message.contains('no rows')) {
    return const NotFoundApiException('Meeting not found.');
  }
  if (message.contains('network') ||
      message.contains('socket') ||
      message.contains('failed to host')) {
    return const NetworkApiException();
  }
  if (message.contains('permission') ||
      message.contains('denied') ||
      message.contains('jwt')) {
    return const PermissionApiException(
      'You do not have access to this meeting.',
    );
  }
  return ApiException('Could not load meetings. Please try again.');
}
