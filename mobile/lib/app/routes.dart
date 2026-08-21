/// Centralised route path constants for Nutrivoya.
class NutrivoyaRoutes {
  NutrivoyaRoutes._();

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

  static String meetingDetailFor(String id) => '/meetings/$id';
  static String conferenceRoomFor(String id) => '/conference/$id';
}
