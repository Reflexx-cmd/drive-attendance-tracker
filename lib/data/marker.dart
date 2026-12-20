import '../core/format.dart';
import 'models.dart';
import 'repository.dart';
import 'schedule.dart';

/// Marks attendance. Every change saves at once and offers Undo.
class Marker {
  Marker(this.repo, this.entries);
  final AttendanceRepository repo;
  final Map<String, Entry> entries;

  Entry _entry(DateTime date, Slot slot, String status) => Entry(
    id: entryId(date, slot.session),
    subjectId: slot.subject.id,
    subjectName: slot.subject.name,
    date: dateKey(date),
    label: '${slot.session.type} ${clockText(slot.session.start)}',
    units: slot.session.units,
    status: status,
  );

  /// Whole-day actions offer Undo. Single marks do not: tap the same
  /// button again to clear it.
  void _apply(Map<String, Entry?> changes, String message) {
    final before = {for (final id in changes.keys) id: entries[id]};
    repo.applyEntries(changes);
    noticeWithUndo(message, () => repo.applyEntries(before));
  }

  /// Sets one session. A null [status] clears the mark.
  void set(DateTime date, Slot slot, String? status) => repo.applyEntries({
    entryId(date, slot.session): status == null
        ? null
        : _entry(date, slot, status),
  });

  void presentUnmarked(DateTime date, List<Slot> slots) {
    final open = slots
        .where((s) => !entries.containsKey(entryId(date, s.session)))
        .toList();
    if (open.isEmpty) {
      notice('Every class is already marked.');
      return;
    }
    _apply({
      for (final s in open)
        entryId(date, s.session): _entry(date, s, Status.present),
    }, '${open.length} marked present');
  }

  void cancelDay(DateTime date, List<Slot> slots) => _apply({
    for (final s in slots)
      entryId(date, s.session): _entry(date, s, Status.cancelled),
  }, 'Day cancelled');
}
