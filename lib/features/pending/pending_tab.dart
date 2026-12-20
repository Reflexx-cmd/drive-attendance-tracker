import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/marker.dart';
import '../../data/models.dart';
import '../../data/schedule.dart';
import '../../data/workspace_data.dart';
import '../../widgets/day_menu.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_list.dart';
import '../today/session_tile.dart';

/// Past classes that were never marked. Pending is not counted as absent.
///
/// Marks are staged on the screen first, so a class does not leave the list
/// while the person is still choosing. Each day has a Confirm button that
/// shows what will be saved and writes it in one batch.
class PendingTab extends StatefulWidget {
  const PendingTab({super.key, required this.data, required this.marker});
  final WorkspaceData data;
  final Marker marker;

  @override
  State<PendingTab> createState() => _PendingTabState();
}

class _PendingTabState extends State<PendingTab> {
  static const _firstPage = 7;
  bool _showAll = false;

  /// Staged status per entry id. Nothing is saved until the day is confirmed.
  /// A key is present only while a status is staged.
  final Map<String, String?> _staged = {};

  @override
  void didUpdateWidget(PendingTab old) {
    super.didUpdateWidget(old);
    // A sync can remove a class from Pending (marked on another phone).
    final open = {
      for (final e in widget.data.pending.entries)
        for (final slot in e.value) entryId(e.key, slot.session),
    };
    _staged.removeWhere((id, _) => !open.contains(id));
  }

  void _stage(DateTime date, Slot slot, String? status) => setState(() {
    final id = entryId(date, slot.session);
    if (status == null) {
      _staged.remove(id);
    } else {
      _staged[id] = status;
    }
  });

  void _stageAll(DateTime date, List<Slot> slots, String status) =>
      setState(() {
        for (final slot in slots) {
          _staged[entryId(date, slot.session)] = status;
        }
      });

  int _stagedCount(DateTime date, List<Slot> slots) => slots
      .where((s) => _staged[entryId(date, s.session)] != null)
      .length;

  Future<void> _confirm(DateTime date, List<Slot> slots) async {
    final marks = [
      for (final slot in slots)
        if (_staged[entryId(date, slot.session)] case final status?)
          (slot: slot, status: status),
    ];
    if (marks.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _ConfirmDialog(date: date, marks: marks),
    );
    if (ok != true || !mounted) return;
    final entries = widget.data.entryById;
    final changes = <String, Entry?>{
      for (final m in marks)
        entryId(date, m.slot.session): Entry(
          id: entryId(date, m.slot.session),
          subjectId: m.slot.subject.id,
          subjectName: m.slot.subject.name,
          date: dateKey(date),
          label:
              '${m.slot.session.type} ${clockText(m.slot.session.start)}',
          units: m.slot.session.units,
          status: m.status,
        ),
    };
    final before = {for (final id in changes.keys) id: entries[id]};
    final repo = widget.marker.repo;
    repo.applyEntries(changes);
    noticeWithUndo(
      '${marks.length} ${marks.length == 1 ? 'class' : 'classes'} saved',
      () => repo.applyEntries(before),
    );
    setState(() => _staged.removeWhere((id, _) => changes.containsKey(id)));
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.data.pending.entries.toList();
    if (days.isEmpty) {
      return const EmptyState(
        icon: Icons.task_alt,
        message: 'All caught up. No unmarked classes.',
      );
    }
    final shown = _showAll ? days : days.take(_firstPage).toList();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final total = widget.data.pendingCount;
    return PageList(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, Space.s),
          child: Text(
            '$total ${total == 1 ? 'CLASS' : 'CLASSES'} ACROSS ${days.length} ${days.length == 1 ? 'DAY' : 'DAYS'}',
            style: monoStyle(
              weight: FontWeight.w600,
              letterSpacing: 0.8,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final day in shown) ...[
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    prettyDate(day.key),
                    style: text.titleSmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      _stageAll(day.key, day.value, Status.present),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: Icon(
                    Icons.done_all,
                    size: 16,
                    color: Health.safe.color(context),
                  ),
                  label: Text(
                    'All present',
                    style: monoStyle(
                      size: 11,
                      weight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                DayMenu(
                  onCancelDay: () =>
                      _stageAll(day.key, day.value, Status.cancelled),
                ),
              ],
            ),
          ),
          for (final slot in day.value)
            SessionTile(
              slot: slot,
              status: _staged[entryId(day.key, slot.session)],
              onChanged: (status) => _stage(day.key, slot, status),
            ),
          if (_stagedCount(day.key, day.value) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: Space.s),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _confirm(day.key, day.value),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Confirm'),
                ),
              ),
            ),
        ],
        if (!_showAll && days.length > _firstPage)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: OutlinedButton(
              onPressed: () => setState(() => _showAll = true),
              child: Text('Show ${days.length - _firstPage} older days'),
            ),
          ),
      ],
    );
  }
}

/// Lists every staged class of one day. Pops true when the person confirms.
class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.date, required this.marks});
  final DateTime date;
  final List<({Slot slot, String status})> marks;

  Color _tone(BuildContext context, String status) => switch (status) {
    Status.present => Health.safe.color(context),
    Status.absent => Health.risk.color(context),
    _ => Health.edge.color(context),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text('Confirm ${prettyDate(date)}'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: marks.length,
          separatorBuilder: (_, _) => Divider(
            height: Space.m,
            color: scheme.outlineVariant,
          ),
          itemBuilder: (context, i) {
            final m = marks[i];
            final s = m.slot.session;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.slot.subject.name,
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.type} · ${clockText(s.start)}–${clockText(s.end)}',
                        style: monoStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Text(
                  Status.label(m.status).toUpperCase(),
                  style: monoStyle(
                    size: 11,
                    weight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: _tone(context, m.status),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}
