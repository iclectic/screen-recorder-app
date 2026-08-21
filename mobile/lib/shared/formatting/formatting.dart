import 'package:intl/intl.dart';

/// Human-friendly date formatting helpers for Nutrivoya.
class NutrivoyaFormatting {
  NutrivoyaFormatting._();

  /// "Today", "Yesterday", a weekday name, or a short date for older items.
  static String relativeDay(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(date.year, date.month, date.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff == -1) return 'Tomorrow';
    if (diff > 0 && diff < 7) return DateFormat('EEEE').format(date);
    return DateFormat('MMM d, y').format(date);
  }

  /// "14:00" style time.
  static String time(DateTime date) => DateFormat('HH:mm').format(date);

  /// A short timestamp like "Today, 14:00".
  static String dayAndTime(DateTime date) =>
      '${relativeDay(date)}, ${time(date)}';
}
