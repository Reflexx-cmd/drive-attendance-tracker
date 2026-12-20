import 'package:flutter_test/flutter_test.dart';
import 'package:universal_attendance_tracker/data/models.dart';
import 'package:universal_attendance_tracker/data/schedule.dart';

Entry entry(String status, int units) => Entry(
  id: 'id',
  subjectId: 's',
  subjectName: 'Subject',
  date: '2026-09-30',
  label: 'Session',
  units: units,
  status: status,
);

Session session(String id, int day, {int start = 540, int end = 600}) =>
    Session(id: id, day: day, type: 'Lecture', units: 1, start: start, end: end);

Subject subject(String id, List<Session> sessions, {bool archived = false}) =>
    Subject(
      id: id,
      name: id,
      target: 75,
      sessions: sessions,
      archived: archived,
    );

void main() {
  test('totals count present and absent, ignore cancelled', () {
    final s = AttendanceStats([
      entry('present', 8),
      entry('absent', 2),
      entry('excluded', 50),
    ], 75);
    expect(s.total, 10);
    expect(s.attended, 8);
    expect(s.percentage, 80);
    expect(s.safeUnits, 0);
  });
  test('safe skip respects weight and exact boundary', () {
    final s = AttendanceStats([entry('present', 12)], 75);
    expect(s.safeUnits, 4);
    expect(s.safeSessions(2), 2);
    expect(
      AttendanceStats([entry('present', 3), entry('absent', 1)], 75).safeUnits,
      0,
    );
  });
  test('recovery rounds up and handles 100 percent and empty records', () {
    expect(
      AttendanceStats([
        entry('present', 7),
        entry('absent', 3),
      ], 75).recoveryUnits,
      2,
    );
    expect(AttendanceStats([entry('absent', 1)], 100).recoveryUnits, isNull);
    expect(AttendanceStats([entry('present', 1)], 100).recoveryUnits, 0);
    expect(AttendanceStats([], 75).percentage, isNull);
    expect(AttendanceStats([], 75).safeUnits, 0);
  });
  test('formulas are maximal/minimal across all integer targets', () {
    for (var target = 1; target <= 100; target++) {
      for (var attended = 0; attended <= 20; attended++) {
        final s = AttendanceStats([
          entry('present', attended),
          entry('absent', 20 - attended),
        ], target);
        if (attended * 100 >= target * 20) {
          expect(attended * 100 >= target * (20 + s.safeUnits), isTrue);
          expect(attended * 100 < target * (21 + s.safeUnits), isTrue);
        } else if (target < 100) {
          final n = s.recoveryUnits!;
          expect((attended + n) * 100 >= target * (20 + n), isTrue);
          expect((attended + n - 1) * 100 < target * (20 + n - 1), isTrue);
        }
      }
    }
  });
  test('serialization keeps weight and status', () {
    final e = entry('present', 2);
    final back = Entry.fromMap(e.id, e.toMap());
    expect(back.units, 2);
    expect(back.status, 'present');
    expect(back.manual, isFalse);
  });
  test('slotsOn lists active subjects for the weekday, earliest first', () {
    final monday = DateTime(2026, 11, 16); // a Monday
    final slots = slotsOn(monday, [
      subject('late', [session('a', 1, start: 700, end: 760)]),
      subject('early', [session('b', 1)]),
      subject('other day', [session('c', 2)]),
      subject('old', [session('d', 1)], archived: true),
    ]);
    expect(slots.map((s) => s.subject.id), ['early', 'late']);
  });
  test('pending lists unmarked sessions up to today, newest first', () {
    final subjects = [
      subject('math', [session('m1', 1), session('m2', 3)]),
    ];
    final today = DateTime(2026, 11, 18); // Wednesday
    final start = DateTime(2026, 11, 9); // Monday
    final marked = {
      entryId(DateTime(2026, 11, 9), subjects[0].sessions[0]): entry(
        'present',
        1,
      ),
    };
    final result = pendingByDate(
      start: start,
      today: today,
      subjects: subjects,
      entries: marked,
      now: DateTime(2026, 11, 18, 12),
    );
    expect(result.keys.toList(), [
      DateTime(2026, 11, 18), // Wed (today)
      DateTime(2026, 11, 16), // Mon
      DateTime(2026, 11, 11), // Wed
    ]);
  });
  test('pending skips classes of today that have not ended', () {
    final today = DateTime(2026, 11, 18); // Wednesday
    final subjects = [
      subject('math', [session('m1', 3)]), // 09:00-10:00
    ];
    Map<DateTime, List<Slot>> at(DateTime now) => pendingByDate(
      start: today,
      today: today,
      subjects: subjects,
      entries: {},
      now: now,
    );
    expect(at(DateTime(2026, 11, 18, 9, 30)), isEmpty);
    expect(at(DateTime(2026, 11, 18, 9, 59)), isEmpty);
    expect(at(DateTime(2026, 11, 18, 10)).keys.toList(), [today]);
    expect(at(DateTime(2026, 11, 18, 18)).keys.toList(), [today]);
  });
  test('pending without a clock never lists today', () {
    final today = DateTime(2026, 11, 18);
    final result = pendingByDate(
      start: today,
      today: today,
      subjects: [
        subject('math', [session('m1', 3)]),
      ],
      entries: {},
    );
    expect(result, isEmpty);
  });
  test('sunday is off by default and saturday can follow a weekday', () {
    final subjects = [
      subject('math', [session('m1', 1), session('m7', 7)]),
    ];
    final profile = Profile(
      start: '2026-11-01',
      saturday: const DayRule(enabled: true, follow: {'2026-11-21': 1}),
    );
    final saturday = DateTime(2026, 11, 21);
    final sunday = DateTime(2026, 11, 22);
    expect(slotsOn(saturday, subjects, profile: profile).single.session.id, 'm1');
    expect(slotsOn(DateTime(2026, 11, 28), subjects, profile: profile), isEmpty);
    expect(slotsOn(sunday, subjects, profile: profile), isEmpty);
    final sundayOn = Profile(
      start: '2026-11-01',
      sunday: const DayRule(enabled: true),
    );
    expect(slotsOn(sunday, subjects, profile: sundayOn).single.session.id, 'm7');
  });
  test('pending ignores weekend days before they were switched on', () {
    final subjects = [
      subject('math', [session('m6', 6)]),
    ];
    final today = DateTime(2026, 11, 29); // Sunday
    Map<DateTime, List<Slot>> run(Profile p) => pendingByDate(
      start: DateTime(2026, 11, 1),
      today: today,
      subjects: subjects,
      entries: {},
      profile: p,
    );
    // Saturdays: 7, 14, 21, 28 Nov.
    expect(run(Profile(start: '2026-11-01')).length, 4);
    final late = Profile(
      start: '2026-11-01',
      saturday: const DayRule(enabled: true, since: '2026-11-21'),
    );
    expect(run(late).keys.toList(), [
      DateTime(2026, 11, 28),
      DateTime(2026, 11, 21),
    ]);
    final special = Profile(
      start: '2026-11-01',
      saturday: const DayRule(
        enabled: true,
        since: '2026-11-21',
        follow: {'2026-11-14': 6}, // a special Saturday that runs as itself
      ),
    );
    expect(run(special).keys.toList(), [
      DateTime(2026, 11, 28),
      DateTime(2026, 11, 21),
      DateTime(2026, 11, 14),
    ]);
  });
  test('weekend rules and full names survive saving', () {
    final profile = Profile.fromMap({
      'saturday': {
        'enabled': false,
        'follow': {'2026-11-21': 2},
      },
    });
    expect(profile.saturday.enabled, isFalse);
    expect(profile.saturday.follow['2026-11-21'], 2);
    expect(profile.saturday.since, isNull);
    final dated = Profile.fromMap({
      'sunday': {'enabled': true, 'since': '2026-12-20'},
    });
    expect(dated.sunday.since, '2026-12-20');
    expect(DayRule.fromMap(dated.sunday.toMap(), defaultEnabled: false).since,
        '2026-12-20');
    expect(profile.sunday.enabled, isFalse);
    expect(Profile.fromMap({}).saturday.enabled, isTrue);
    final s = Subject(
      id: 'x',
      name: 'DS',
      fullName: 'Data Structures',
      target: 75,
      sessions: [session('a', 1)],
    );
    final back = Subject.fromMap('x', s.toMap());
    expect(back.fullName, 'Data Structures');
    expect(Subject.fromMap('y', {...s.toMap()}..remove('fullName')).displayFull, 'DS');
  });
  test('excluded dates hide sessions and pending', () {
    final profile = Profile(
      start: '2026-11-09',
      exclusions: [
        Exclusion(start: '2026-11-16', end: '2026-11-16', reason: 'Break'),
      ],
    );
    final subjects = [
      subject('math', [session('m1', 1)]),
    ];
    final monday = DateTime(2026, 11, 16);
    expect(slotsOn(monday, subjects), hasLength(1));
    expect(slotsOn(monday, subjects, profile: profile), isEmpty);
    final result = pendingByDate(
      start: DateTime(2026, 11, 9),
      today: DateTime(2026, 11, 18),
      subjects: subjects,
      entries: {},
      profile: profile,
    );
    expect(result.keys.toList(), [DateTime(2026, 11, 9)]);
  });
  test('profile reads defaults and saved settings', () {
    final empty = Profile.fromMap({});
    expect(empty.defaultTarget, 75);
    expect(empty.theme, 'system');
    final saved = Profile.fromMap({
      'start': '2026-01-01',
      'defaultTarget': 80,
      'theme': 'dark',
      'exclusions': [
        {'start': '2026-02-01', 'end': '2026-02-03', 'reason': 'Break'},
      ],
    });
    expect(saved.defaultTarget, 80);
    expect(saved.exclusionFor(DateTime(2026, 2, 2))?.reason, 'Break');
    expect(saved.exclusionFor(DateTime(2026, 2, 4)), isNull);
  });
}
