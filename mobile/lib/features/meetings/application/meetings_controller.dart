import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/models/meeting.dart';
import '../data/meeting_repository.dart';
import 'meeting_providers.dart';

/// Coarse state for async list operations.
enum ListStatus { initial, loading, success, empty, error }

class MeetingsListState {
  const MeetingsListState({
    this.meetings = const [],
    this.status = ListStatus.initial,
    this.error,
  });

  final List<Meeting> meetings;
  final ListStatus status;
  final String? error;

  MeetingsListState copyWith({
    List<Meeting>? meetings,
    ListStatus? status,
    String? error,
    bool clearError = false,
  }) {
    return MeetingsListState(
      meetings: meetings ?? this.meetings,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Controls the list of meetings shown on the Meetings tab and Home screen.
class MeetingsController extends StateNotifier<MeetingsListState> {
  MeetingsController(this._repository) : super(const MeetingsListState());

  final MeetingRepository _repository;

  Future<void> refresh() async {
    state = state.copyWith(status: ListStatus.loading, clearError: true);
    try {
      final meetings = await _repository.listMeetings();
      state = MeetingsListState(
        meetings: meetings,
        status: meetings.isEmpty ? ListStatus.empty : ListStatus.success,
      );
    } on ApiException catch (e) {
      state = state.copyWith(status: ListStatus.error, error: e.message);
    } catch (_) {
      state = state.copyWith(
        status: ListStatus.error,
        error: 'Could not load meetings. Please try again.',
      );
    }
  }
}

final meetingsControllerProvider =
    StateNotifierProvider<MeetingsController, MeetingsListState>((ref) {
      final repository = ref.watch(meetingRepositoryProvider);
      return MeetingsController(repository);
    });

/// Fetches a single meeting by id, used by the detail page.
final meetingByIdProvider = FutureProvider.family<Meeting, String>((
  ref,
  id,
) async {
  final repository = ref.watch(meetingRepositoryProvider);
  return repository.getMeeting(id);
});
