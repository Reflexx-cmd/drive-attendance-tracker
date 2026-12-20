import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_list.dart';

/// Holidays and other date ranges hidden from Today and Pending.
class ExclusionsPage extends StatefulWidget {
  const ExclusionsPage({super.key, required this.source, required this.repo});
  final ValueListenable<WorkspaceData?> source;
  final AttendanceRepository repo;

  @override
  State<ExclusionsPage> createState() => _ExclusionsPageState();
}

class _ExclusionsPageState extends State<ExclusionsPage> {
  void _save(List<Exclusion> list) {
    list.sort((a, b) => a.start.compareTo(b.start));
    widget.repo.saveProfile({'exclusions': list.map((e) => e.toMap()).toList()});
  }

  Future<void> _add(List<Exclusion> current) async {
    final today = dayOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today.add(const Duration(days: 730)),
      helpText: 'Choose the days to exclude',
    );
    if (range == null || !mounted) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null) return;
    _save([
      ...current,
      Exclusion(
        start: dateKey(range.start),
        end: dateKey(range.end),
        reason: reason,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<WorkspaceData?>(
    valueListenable: widget.source,
    builder: (context, data, _) {
      final list = [...?data?.profile.exclusions];
      return Scaffold(
        appBar: AppBar(
          title: const Text('Holidays'),
          actions: [
            TextButton.icon(
              onPressed: () => _add(list),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
            const SizedBox(width: Space.s),
          ],
        ),
        body: list.isEmpty
            ? EmptyState(
                icon: Icons.beach_access_outlined,
                message: 'No excluded days. Add holidays or breaks here.',
                actionLabel: 'Add dates',
                onAction: () => _add(list),
              )
            : PageList(
                children: [
                  for (final e in list)
                    Card(
                      child: ListTile(
                        title: Text(
                          e.reason.isEmpty ? 'Excluded' : e.reason,
                        ),
                        subtitle: Text(
                          e.start == e.end
                              ? prettyDate(parseDateKey(e.start))
                              : '${prettyDate(parseDateKey(e.start))} – ${prettyDate(parseDateKey(e.end))}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            final before = [...list];
                            _save([
                              for (final x in list)
                                if (x != e) x,
                            ]);
                            noticeWithUndo('Removed', () => _save(before));
                          },
                        ),
                      ),
                    ),
                ],
              ),
      );
    },
  );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();
  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController(text: 'Holiday');

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Reason'),
    content: TextField(
      controller: _reason,
      maxLength: 60,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'For example Diwali break'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _reason.text.trim()),
        child: const Text('Save'),
      ),
    ],
  );
}
