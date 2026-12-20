import '../core/format.dart';
import 'models.dart';

/// A session placed on a subject, used by the Today and Pending tabs.
class Slot {
  Slot(this.subject, this.session);
  final Subject subject;
  final Session session;
}

/// Stable id: one record per date and session, so marks never duplicate.
String entryId(DateTime date, Session session) =>
    '${dateKey(date)}_${session.id}';

/// Sessions of active subjects that happen on [date], earliest first.
/// None on an excluded date or on a weekend day that is switched off.
/// A weekend date with a special rule uses the timetable of that weekday.
List<Slot> slotsOn(DateTime date, List<Subject> subjects, {Profile? profile}) {
  if (profile?.exclusionFor(date) != null) return [];
  var day = date.weekday;
  if (profile != null) {
    final rule = profile.ruleFor(day);
    if (!rule.enabled) return [];
    day = rule.follow[dateKey(date)] ?? day;
  }
  return [
    for (final s in subjects.where((s) => !s.archived))
      for (final session in s.sessions.where((x) => x.day == day))
        Slot(s, session),
  ]..sort((a, b) => a.session.start.compareTo(b.session.start));
}

/// Dates up to and including today (newest first) that still have
/// unmarked sessions. A session of today counts only after its end time
/// has passed at [now]. Without [now], no session of today counts.
Map<DateTime, List<Slot>> pendingByDate({
  required DateTime start,
  required DateTime today,
  required List<Subject> subjects,
  required Map<String, Entry> entries,
  Profile? profile,
  DateTime? now,
}) {
  final nowMinutes = now == null ? 0 : now.hour * 60 + now.minute;
  // A weekend day counts from the date it was switched on.
  bool beforeSwitchOn(DateTime day) {
    if (profile == null || day.weekday < 6) return false;
    final rule = profile.ruleFor(day.weekday);
    final key = dateKey(day);
    final since = rule.since;
    return since != null &&
        key.compareTo(since) < 0 &&
        !rule.follow.containsKey(key);
  }

  final result = <DateTime, List<Slot>>{};
  for (
    var day = today;
    !day.isBefore(start);
    day = day.subtract(const Duration(days: 1))
  ) {
    if (beforeSwitchOn(day)) continue;
    final open = [
      for (final slot in slotsOn(day, subjects, profile: profile))
        if (!entries.containsKey(entryId(day, slot.session)) &&
            (day != today || slot.session.end <= nowMinutes))
          slot,
    ];
    if (open.isNotEmpty) result[day] = open;
  }
  return result;
}
