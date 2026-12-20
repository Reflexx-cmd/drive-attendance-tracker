import 'package:material_ui/material_ui.dart';

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Storage key for a calendar day, e.g. `2026-11-18`.
String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Drops the time part so dates compare by calendar day.
DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime parseDateKey(String key) => dayOnly(DateTime.parse(key));

/// `Wed, 18 Nov`, or `Wed, 18 Nov 2025` when not in [today]'s year.
String prettyDate(DateTime date, {DateTime? today}) {
  final year = (today ?? DateTime.now()).year;
  final base =
      '${weekdayShort[date.weekday - 1]}, ${date.day} ${monthShort[date.month - 1]}';
  return date.year == year ? base : '$base ${date.year}';
}

/// `18 Nov`, or `18 Nov 2025` when not in [today]'s year.
String dayMonth(DateTime date, {DateTime? today}) {
  final year = (today ?? DateTime.now()).year;
  final base = '${date.day} ${monthShort[date.month - 1]}';
  return date.year == year ? base : '$base ${date.year}';
}

/// `Thursday, Oct 24`, with the year when not in [today]'s year.
String longDate(DateTime date, {DateTime? today}) {
  final year = (today ?? DateTime.now()).year;
  final base =
      '${weekdayNames[date.weekday - 1]}, ${monthShort[date.month - 1]} ${date.day}';
  return date.year == year ? base : '$base ${date.year}';
}

/// `12:40 PM`
String clock12(DateTime time) {
  final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m ${time.hour < 12 ? 'AM' : 'PM'}';
}

/// `WED`
String weekdayUpper(DateTime date) =>
    weekdayShort[date.weekday - 1].toUpperCase();

/// `540` becomes `9:00 AM`, `810` becomes `1:30 PM`.
String clockText(int minutes) {
  final hour = (minutes ~/ 60) % 24;
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m ${hour < 12 ? 'AM' : 'PM'}';
}

final messenger = GlobalKey<ScaffoldMessengerState>();

void notice(String text) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Snackbar with an Undo action. Used after every change to attendance.
void noticeWithUndo(String text, VoidCallback undo) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(label: 'Undo', onPressed: undo),
        duration: const Duration(seconds: 5),
      ),
    );
}
