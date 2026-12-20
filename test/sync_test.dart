import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_attendance_tracker/data/drive_gateway.dart';
import 'package:universal_attendance_tracker/data/models.dart';
import 'package:universal_attendance_tracker/data/repository.dart';
import 'package:universal_attendance_tracker/data/sync_doc.dart';
import 'package:universal_attendance_tracker/data/workspace_data.dart';

class FakeDrive implements DriveGateway {
  String? text;
  bool down = false;
  int uploads = 0;
  @override
  Future<String?> download() async {
    if (down) throw DriveUnavailable('offline');
    return text;
  }

  @override
  Future<void> upload(String json) async {
    if (down) throw DriveUnavailable('offline');
    text = json;
    uploads++;
  }
}

Entry mark(String id, String status) => Entry(
  id: id,
  subjectId: 's1',
  subjectName: 'Math',
  date: id.substring(0, 10),
  label: 'Lecture 09:00',
  units: 1,
  status: status,
);

Subject math() => Subject(
  id: 's1',
  name: 'Math',
  fullName: 'Engineering Mathematics',
  target: 75,
  sessions: [
    Session(id: 'a', day: 1, type: 'Lecture', units: 1, start: 540, end: 600),
  ],
);

void main() {
  late SharedPreferences prefs;
  late FakeDrive drive;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    drive = FakeDrive();
  });

  AttendanceRepository phone(String id, {bool withDrive = true}) =>
      AttendanceRepository(
        accountId: id,
        prefs: prefs,
        gateway: withDrive ? drive : null,
        debounce: const Duration(days: 1), // tests sync by hand
        poll: const Duration(days: 1),
      );

  group('SyncDoc', () {
    test('newer change wins, records from both sides are kept', () {
      final a = SyncDoc(), b = SyncDoc();
      a.putRecord(a.entries, 'x', {'status': 'present'}, 100);
      b.putRecord(b.entries, 'x', {'status': 'absent'}, 200);
      b.putRecord(b.entries, 'y', {'status': 'present'}, 50);
      final m = a.merged(b, nowMs: 300);
      expect(m.entries['x']!['status'], 'absent');
      expect(m.entries.keys, containsAll(['x', 'y']));
    });

    test('a delete beats an older edit and survives merge both ways', () {
      final a = SyncDoc(), b = SyncDoc();
      a.putRecord(a.entries, 'x', {'status': 'present'}, 100);
      b.deleteRecord(b.entries, 'x', 200);
      expect(a.merged(b, nowMs: 300).live(a.merged(b, nowMs: 300).entries), isEmpty);
      final back = b.merged(a, nowMs: 300);
      expect(back.live(back.entries), isEmpty);
    });

    test('profile merges field by field', () {
      final a = SyncDoc(), b = SyncDoc();
      a.setProfile({'theme': 'dark', 'defaultTarget': 80}, 100);
      b.setProfile({'theme': 'light'}, 200);
      final m = a.merged(b, nowMs: 300);
      expect(m.profile['theme'], 'light');
      expect(m.profile['defaultTarget'], 80);
    });

    test('json round trip keeps data and sameAs ignores key order', () {
      final a = SyncDoc();
      a.putRecord(a.subjects, 's', math().toMap(), 10);
      a.setProfile({'start': '2026-07-01'}, 10);
      final b = SyncDoc.fromJson(a.toJson());
      expect(b.sameAs(a), isTrue);
      expect(Subject.fromMap('s', b.subjects['s']!).fullName,
          'Engineering Mathematics');
    });

    test('old delete markers are dropped', () {
      final a = SyncDoc();
      a.deleteRecord(a.entries, 'x', 1000);
      final m = a.merged(SyncDoc(), nowMs: 1000 + 181 * 24 * 60 * 60 * 1000);
      expect(m.entries, isEmpty);
    });
  });

  group('repository', () {
    test('changes are saved on the phone with no network', () {
      final r = phone('me', withDrive: false);
      r.saveSubject(math());
      r.applyEntries({'2026-11-20_a': mark('2026-11-20_a', Status.present)});
      r.dispose();

      final again = phone('me', withDrive: false);
      expect(again.data.value!.subjects.single.name, 'Math');
      expect(again.data.value!.entries.single.status, Status.present);
      expect(again.data.value!.sync, SyncState.off);
      again.dispose();
    });

    test('backup reaches Drive and a second phone sees it', () async {
      final a = phone('a');
      a.saveSubject(math());
      a.applyEntries({'2026-11-20_a': mark('2026-11-20_a', Status.present)});
      expect(a.data.value!.sync, SyncState.pending);
      await a.syncNow();
      expect(a.data.value!.sync, SyncState.synced);
      expect(drive.text, isNotNull);

      final b = phone('b');
      await b.syncNow();
      expect(b.data.value!.subjects.single.name, 'Math');
      expect(b.data.value!.entries.single.status, Status.present);

      // delete on phone b reaches phone a
      b.applyEntries({'2026-11-20_a': null});
      await b.syncNow();
      await a.syncNow();
      expect(a.data.value!.entries, isEmpty);
      a.dispose();
      b.dispose();
    });

    test('offline changes wait and upload later', () async {
      final r = phone('me');
      drive.down = true;
      r.saveSubject(math());
      await r.syncNow();
      expect(r.data.value!.sync, SyncState.offline);
      expect(r.hasUnsynced, isTrue);
      expect(drive.text, isNull);

      drive.down = false;
      await r.syncNow();
      expect(r.data.value!.sync, SyncState.synced);
      expect(r.hasUnsynced, isFalse);
      expect(SyncDoc.fromJson(drive.text).subjects.containsKey('s1'), isTrue);
      r.dispose();
    });

    test('start date: saved once, and a new phone keeps the old one', () async {
      final a = phone('a');
      await a.syncNow();
      final first = SyncDoc.fromJson(drive.text).profile['start'];
      expect(first, isNotNull);
      a.dispose();

      // new phone with a different local fallback date
      final b = AttendanceRepository(
        accountId: 'b',
        prefs: prefs,
        gateway: drive,
        debounce: const Duration(days: 1),
        poll: const Duration(days: 1),
        clock: () => DateTime.now().add(const Duration(days: 40)),
      );
      await b.syncNow();
      expect(b.data.value!.profile.start, first);
      b.dispose();
    });

    test('a damaged record is skipped instead of breaking the app', () async {
      drive.text =
          '{"v":1,"entries":{"bad":{"_u":5}},"subjects":{},"profile":{}}';
      final r = phone('me');
      await r.syncNow();
      expect(r.data.value!.entries, isEmpty);
      r.dispose();
    });
  });
}
