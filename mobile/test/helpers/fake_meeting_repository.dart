import 'package:nutrivoya/core/api/api_exception.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/features/meetings/data/meeting_repository.dart';

/// A fake [MeetingRepository] for tests.
class FakeMeetingRepository implements MeetingRepository {
  FakeMeetingRepository({List<Meeting>? meetings}) : _meetings = meetings ?? [];

  List<Meeting> _meetings;
  bool failList = false;
  bool failGet = false;

  @override
  Future<List<Meeting>> listMeetings() async {
    if (failList) throw const NetworkApiException();
    return List.of(_meetings);
  }

  @override
  Future<Meeting> getMeeting(String id) async {
    if (failGet) throw const NotFoundApiException('Meeting not found.');
    return _meetings.firstWhere((m) => m.id == id);
  }

  @override
  Future<Meeting> createMeeting({
    required String title,
    required MeetingType type,
  }) async {
    final meeting = Meeting(
      id: 'm${_meetings.length + 1}',
      ownerId: 'u1',
      title: title,
      type: type,
      status: MeetingStatus.scheduled,
      createdAt: DateTime(2026, 1, 1),
    );
    _meetings.add(meeting);
    return meeting;
  }

  @override
  Future<Meeting> updateMeeting(Meeting meeting) async {
    _meetings = _meetings.map((m) => m.id == meeting.id ? meeting : m).toList();
    return meeting;
  }
}
