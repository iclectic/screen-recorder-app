/// Centralised route path constants for Nimiteim.
class NimiteimRoutes {
  NimiteimRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String home = '/';
  static const String meetings = '/meetings';
  static const String meetingDetail = '/meetings/:id';
  static const String record = '/record';
  static const String conferenceNew = '/conference/new';
  static const String conferenceRoom = '/conference/:id';
  static const String settings = '/settings';

  static String meetingDetailFor(String id, {String? segmentId}) {
    if (segmentId == null || segmentId.isEmpty) return '/meetings/$id';
    return '/meetings/$id?line=${Uri.encodeQueryComponent(segmentId)}';
  }

  static String conferenceRoomFor(String id) => '/conference/$id';
}
