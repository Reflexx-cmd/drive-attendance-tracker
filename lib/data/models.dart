import '../core/format.dart';

/// One weekly class slot of a subject. [day] is 1 (Mon) to 7 (Sun).
/// [units] is how many classes it counts as (a lab can count as 2).
class Session {
  Session({
    required this.id,
    required this.day,
    required this.type,
    required this.units,
    required this.start,
    required this.end,
  });
  final String id, type;
  final int day, units, start, end;
  Map<String, dynamic> toMap() => {
    'id': id,
    'day': day,
    'type': type,
    'units': units,
    'start': start,
    'end': end,
  };
  factory Session.fromMap(Map<String, dynamic> m) => Session(
    id: m['id'],
    day: m['day'],
    type: m['type'],
    units: m['units'],
    start: m['start'],
    end: m['end'],
  );
}

class Subject {
  Subject({
    required this.id,
    required this.name,
    required this.target,
    required this.sessions,
    this.fullName = '',
    this.archived = false,
  });

  /// [name] is the short name. It is shown everywhere.
  /// [fullName] is shown only in the Timetable tab.
  final String id, name, fullName;
  final int target;
  final bool archived;
  final List<Session> sessions;

  /// Full name, or the short name for subjects saved without one.
  String get displayFull => fullName.isEmpty ? name : fullName;

  Map<String, dynamic> toMap() => {
    'name': name,
    'fullName': fullName,
    'target': target,
    'archived': archived,
    'sessions': sessions.map((s) => s.toMap()).toList(),
  };
  factory Subject.fromMap(String id, Map<String, dynamic> m) => Subject(
    id: id,
    name: m['name'],
    fullName: m['fullName'] ?? '',
    target: m['target'],
    archived: m['archived'] ?? false,
    sessions: (m['sessions'] as List)
        .map((s) => Session.fromMap(Map<String, dynamic>.from(s)))
        .toList(),
  );
}

/// A holiday or any date range hidden from Today and Pending.
class Exclusion {
  Exclusion({required this.start, required this.end, required this.reason});
  final String start, end, reason; // dates as yyyy-mm-dd, both included
  bool contains(DateTime date) {
    final key = dateKey(date);
    return key.compareTo(start) >= 0 && key.compareTo(end) <= 0;
  }

  Map<String, dynamic> toMap() => {
    'start': start,
    'end': end,
    'reason': reason,
  };
  factory Exclusion.fromMap(Map<String, dynamic> m) =>
      Exclusion(start: m['start'], end: m['end'], reason: m['reason'] ?? '');
}

/// Whether a weekend day has classes, and which dates borrow another
/// weekday's timetable. Example: one Saturday that follows Monday.
class DayRule {
  const DayRule({required this.enabled, this.follow = const {}, this.since});
  final bool enabled;

  /// Date key (yyyy-mm-dd) the day was switched on. Pending ignores earlier
  /// dates of this weekday, so switching a day on later does not bring back
  /// every old weekend. Null means no limit (counts from the start date).
  final String? since;

  /// Date key (yyyy-mm-dd) to the weekday (1 Mon to 5 Fri) it follows.
  final Map<String, int> follow;

  DayRule copyWith({bool? enabled, Map<String, int>? follow, String? since}) =>
      DayRule(
        enabled: enabled ?? this.enabled,
        follow: follow ?? this.follow,
        since: since ?? this.since,
      );
  Map<String, dynamic> toMap() => {
    'enabled': enabled,
    'follow': follow,
    if (since != null) 'since': since,
  };
  factory DayRule.fromMap(Object? raw, {required bool defaultEnabled}) {
    final m = raw is Map ? raw : const {};
    final follow = m['follow'];
    return DayRule(
      enabled: m['enabled'] ?? defaultEnabled,
      since: m['since'] as String?,
      follow: {
        if (follow is Map)
          for (final e in follow.entries) e.key as String: e.value as int,
      },
    );
  }
}

/// Per-user settings.
class Profile {
  Profile({
    required this.start,
    this.defaultTarget = 75,
    this.theme = 'system',
    this.exclusions = const [],
    this.saturday = const DayRule(enabled: true),
    this.sunday = const DayRule(enabled: false),
  });

  /// Attendance is counted from this date. Earlier records are kept.
  final String start;

  /// Target percent suggested for new subjects.
  final int defaultTarget;

  /// `system`, `light` or `dark`.
  final String theme;
  final List<Exclusion> exclusions;
  final DayRule saturday, sunday;

  /// Monday to Friday are always on. Saturday and Sunday have their own rule.
  DayRule ruleFor(int weekday) => switch (weekday) {
    6 => saturday,
    7 => sunday,
    _ => const DayRule(enabled: true),
  };

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
    start: m['start'] ?? dateKey(DateTime.now()),
    defaultTarget: m['defaultTarget'] ?? 75,
    theme: m['theme'] ?? 'system',
    exclusions: (m['exclusions'] as List? ?? [])
        .map((e) => Exclusion.fromMap(Map<String, dynamic>.from(e)))
        .toList(),
    saturday: DayRule.fromMap(m['saturday'], defaultEnabled: true),
    sunday: DayRule.fromMap(m['sunday'], defaultEnabled: false),
  );

  Exclusion? exclusionFor(DateTime date) =>
      exclusions.where((e) => e.contains(date)).firstOrNull;
}

abstract final class Status {
  static const present = 'present';
  static const absent = 'absent';
  static const cancelled = 'excluded'; // stored name kept for old records
  static String label(String status) => switch (status) {
    present => 'Present',
    absent => 'Absent',
    _ => 'Cancelled',
  };
}

class Entry {
  Entry({
    required this.id,
    required this.subjectId,
    required this.subjectName,
    required this.date,
    required this.label,
    required this.units,
    required this.status,
    this.manual = false,
  });
  final String id, subjectId, subjectName, date, label, status;
  final int units;
  final bool manual;
  Map<String, dynamic> toMap() => {
    'subjectId': subjectId,
    'subjectName': subjectName,
    'date': date,
    'label': label,
    'units': units,
    'status': status,
    'manual': manual,
  };
  factory Entry.fromMap(String id, Map<String, dynamic> m) => Entry(
    id: id,
    subjectId: m['subjectId'],
    subjectName: m['subjectName'],
    date: m['date'],
    label: m['label'],
    units: m['units'],
    status: m['status'],
    manual: m['manual'] ?? false,
  );
}

/// Counts every present and absent entry. Cancelled entries are ignored.
class AttendanceStats {
  AttendanceStats(Iterable<Entry> entries, this.target) {
    for (final e in entries.where((e) => e.status != Status.cancelled)) {
      total += e.units;
      if (e.status == Status.present) attended += e.units;
    }
  }
  final int target;
  int attended = 0, total = 0;
  double? get percentage => total == 0 ? null : attended * 100 / total;
  int get safeUnits =>
      total == 0
      ? 0
      : ((attended * 100 ~/ target) - total).clamp(0, 1 << 50).toInt();

  /// Classes to attend in a row to reach the target. 0 when already there.
  /// Null when target is 100% and an absence exists (cannot recover).
  int? get recoveryUnits => attended * 100 >= target * total
      ? 0
      : target == 100
      ? null
      : (target * total - attended * 100 + (100 - target) - 1) ~/
            (100 - target);
  int safeSessions(int weight) => safeUnits ~/ weight;
}
