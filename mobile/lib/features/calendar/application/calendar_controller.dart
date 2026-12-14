import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/calendar_brief.dart';
import '../../../core/intelligence/captured_meeting.dart';
import '../data/calendar_account.dart';

/// Calendar stays off until the person turns it on from the brief.
enum CalendarGate { off, granted, denied }

class CalendarState {
  const CalendarState({
    this.gate = CalendarGate.off,
    this.lead = const Duration(minutes: 15),
    this.nextEvent,
    this.brief,
    this.reminder,
  });

  final CalendarGate gate;
  final Duration lead;
  final CalendarEvent? nextEvent;
  final EventBrief? brief;
  final PlannedReminder? reminder;

  bool get showsEvent => gate == CalendarGate.granted && nextEvent != null;
}

/// Reads the calendar only from [turnOn]. Constructing it does not.
class CalendarController extends StateNotifier<CalendarState> {
  CalendarController(
    this._account, {
    DateTime Function()? clock,
    CalendarState? seed,
  }) : _clock = clock ?? DateTime.now,
       super(seed ?? const CalendarState());

  final CalendarAccount _account;
  final DateTime Function() _clock;

  Future<void> turnOn(List<CapturedMeeting> meetings) async {
    final permission = await _account.permission();
    if (permission != CalendarPermission.granted) {
      state = CalendarState(gate: CalendarGate.denied, lead: state.lead);
      return;
    }
    final events = await _account.upcoming(_clock());
    final next = nextCalendarEvent(events, _clock());
    if (next == null) {
      state = CalendarState(gate: CalendarGate.granted, lead: state.lead);
      return;
    }
    state = CalendarState(
      gate: CalendarGate.granted,
      lead: state.lead,
      nextEvent: next,
      brief: briefForEvent(next, meetings),
      reminder: planReminder(next, state.lead),
    );
  }

  /// Drops the event and the reminder. Notes are not touched.
  void revoke() {
    state = CalendarState(lead: state.lead);
  }

  /// Changes when the reminder fires. This does not read the calendar again.
  void chooseLead(Duration lead) {
    final event = state.nextEvent;
    state = CalendarState(
      gate: state.gate,
      lead: lead,
      nextEvent: event,
      brief: state.brief,
      reminder: event == null ? null : planReminder(event, lead),
    );
  }
}

final calendarAccountProvider = Provider<CalendarAccount>((ref) {
  return const GoogleCalendarAccount();
});

final calendarClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final calendarControllerProvider =
    StateNotifierProvider<CalendarController, CalendarState>((ref) {
      return CalendarController(
        ref.watch(calendarAccountProvider),
        clock: ref.watch(calendarClockProvider),
      );
    });
