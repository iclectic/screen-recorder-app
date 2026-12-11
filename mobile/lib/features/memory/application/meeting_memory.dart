import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';

/// Meetings kept on this device for the current session.
///
/// This is intentionally in memory for now. The audio path points at a file
/// the recorder already wrote; nothing here uploads.
class MeetingMemoryController extends StateNotifier<List<CapturedMeeting>> {
  MeetingMemoryController() : super(const []);

  void add(CapturedMeeting meeting) {
    state = [meeting, ...state.where((item) => item.id != meeting.id)];
  }

  CapturedMeeting? byId(String id) {
    for (final meeting in state) {
      if (meeting.id == id) return meeting;
    }
    return null;
  }
}

final meetingMemoryProvider =
    StateNotifierProvider<MeetingMemoryController, List<CapturedMeeting>>(
      (ref) => MeetingMemoryController(),
    );
