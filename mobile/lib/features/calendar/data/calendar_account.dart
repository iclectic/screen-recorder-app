import '../../../core/intelligence/calendar_brief.dart';

/// Whether this device may read the calendar.
enum CalendarPermission { granted, denied }

/// A read-only calendar. Implementations must not create or edit events.
abstract class CalendarAccount {
  Future<CalendarPermission> permission();

  /// Upcoming events. Called only after [permission] returns granted.
  Future<List<CalendarEvent>> upcoming(DateTime now);
}

/// Google Calendar is the first account. Outlook waits until this path is solid.
///
/// This build has no Google sign-in client. Asking returns denied and does
/// not contact Google, so Home stays as it is.
class GoogleCalendarAccount implements CalendarAccount {
  const GoogleCalendarAccount({this.client});

  /// Present only when a Google account is connected on this device.
  final CalendarAccount? client;

  @override
  Future<CalendarPermission> permission() {
    final connected = client;
    if (connected == null) return Future.value(CalendarPermission.denied);
    return connected.permission();
  }

  @override
  Future<List<CalendarEvent>> upcoming(DateTime now) {
    final connected = client;
    if (connected == null) return Future.value(const []);
    return connected.upcoming(now);
  }
}
