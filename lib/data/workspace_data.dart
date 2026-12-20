import '../core/format.dart';
import 'models.dart';
import 'schedule.dart';

/// Where the data stands compared to the Google Drive backup.
enum SyncState {
  /// No backup is set up. Data stays on this phone.
  off,

  /// Changes wait for the next backup.
  pending,
  syncing,
  synced,

  /// The last backup try failed. Changes stay on the phone and retry later.
  offline,
}

/// Everything the tabs need, built once per change.
class WorkspaceData {
  WorkspaceData({
    required this.profile,
    required this.subjects,
    required this.entries,
    required this.sync,
    this.lastSynced,
  });
  final Profile profile;
  final List<Subject> subjects; // sorted by name
  final List<Entry> entries;
  final SyncState sync;
  final DateTime? lastSynced;

  /// True while local changes wait for Google Drive.
  bool get queued => sync == SyncState.pending || sync == SyncState.syncing;

  late final Map<String, Entry> entryById = {for (final e in entries) e.id: e};
  late final List<Subject> active = subjects
      .where((s) => !s.archived)
      .toList();
  late final List<Subject> archived = subjects
      .where((s) => s.archived)
      .toList();
  DateTime get start => parseDateKey(profile.start);

  /// Unmarked sessions that already ended, grouped by date, newest first.
  late final Map<DateTime, List<Slot>> pending = pendingByDate(
    start: start,
    today: dayOnly(DateTime.now()),
    now: DateTime.now(),
    subjects: subjects,
    entries: entryById,
    profile: profile,
  );
  int get pendingCount =>
      pending.values.fold(0, (sum, slots) => sum + slots.length);

  List<Entry> entriesOf(String subjectId) =>
      entries.where((e) => e.subjectId == subjectId).toList()
        ..sort((a, b) {
          final byDate = b.date.compareTo(a.date);
          return byDate != 0 ? byDate : b.id.compareTo(a.id);
        });
}
