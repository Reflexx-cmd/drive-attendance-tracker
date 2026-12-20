import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../timetable/subject_form.dart';
import 'health.dart';
import 'manual_dialog.dart';

/// Details for one subject. Opens from a subject card.
Future<void> showSubjectSheet(
  BuildContext context, {
  required ValueListenable<WorkspaceData?> source,
  required AttendanceRepository repo,
  required String subjectId,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) =>
      _SubjectSheet(source: source, repo: repo, subjectId: subjectId),
);

class _SubjectSheet extends StatefulWidget {
  const _SubjectSheet({
    required this.source,
    required this.repo,
    required this.subjectId,
  });
  final ValueListenable<WorkspaceData?> source;
  final AttendanceRepository repo;
  final String subjectId;

  @override
  State<_SubjectSheet> createState() => _SubjectSheetState();
}

class _SubjectSheetState extends State<_SubjectSheet> {
  String _canMiss(Subject subject, AttendanceStats stats) {
    final parts = <String>[];
    final seen = <String>{};
    for (final s in subject.sessions) {
      if (!seen.add('${s.type}/${s.units}')) continue;
      final n = stats.safeSessions(s.units);
      parts.add('$n ${s.type.toLowerCase()}${n == 1 ? '' : 's'}');
    }
    return parts.join(' · ');
  }

  void _edit(Subject subject, WorkspaceData data) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      subjectFormRoute(
        widget.repo,
        profile: data.profile,
        existing: data.subjects,
        original: subject,
      ),
    );
  }

  Future<void> _delete(Subject subject, WorkspaceData data) async {
    final records = data.entriesOf(subject.id);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${subject.name}?'),
        content: Text(
          'Its ${records.length} attendance records are deleted too. This cannot be undone. Archive it instead to keep the history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    widget.repo.deleteSubject(subject, records.map((e) => e.id));
    Navigator.pop(context);
    notice('${subject.name} deleted.');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<WorkspaceData?>(
    valueListenable: widget.source,
    builder: (context, data, _) {
      final subject = data?.subjects
          .where((s) => s.id == widget.subjectId)
          .firstOrNull;
      if (data == null || subject == null) return const SizedBox.shrink();
      final entries = data.entriesOf(subject.id);
      final stats = AttendanceStats(entries, subject.target);
      final health = healthOf(stats);
      final color = health.color(context);
      final percent = stats.percentage;
      final scheme = Theme.of(context).colorScheme;
      final text = Theme.of(context).textTheme;
      // Everything above the history rows. The rows are built lazily.
      final head = <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.name,
                        style: text.titleLarge,
                      ),
                      if (subject.fullName.isNotEmpty &&
                          subject.fullName != subject.name)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subject.fullName,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Text(
                  percent == null ? '–' : '${percent.toStringAsFixed(1)}%',
                  style: text.headlineSmall?.copyWith(
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ((percent ?? 0) / 100).clamp(0.0, 1.0).toDouble(),
                      minHeight: 6,
                      color: color,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                  Positioned(
                    left: (box.maxWidth * subject.target / 100 - 1)
                        .clamp(0.0, box.maxWidth - 2)
                        .toDouble(),
                    top: 0,
                    bottom: 0,
                    child: Container(width: 2, color: scheme.onSurface),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.s),
            Text(
              '${stats.attended} of ${stats.total} classes attended · target ${subject.target}%',
              style: monoStyle(size: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: Space.xs),
            Row(
              children: [
                Icon(health.icon, size: 16, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    adviceOf(stats),
                    style: text.titleSmall?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (stats.total > 0 && stats.safeUnits > 0) ...[
              const SizedBox(height: Space.xs),
              Text(
                'Can miss: ${_canMiss(subject, stats)}',
                style: monoStyle(size: 11, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: Space.m),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _edit(subject, data),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showManualDialog(
                    context,
                    widget.repo,
                    subjects: data.active,
                    subject: subject,
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add classes'),
                ),
                TextButton.icon(
                  onPressed: () => _delete(subject, data),
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            Text('History', style: text.titleMedium),
            if (entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.m),
                child: Text('Nothing marked yet.'),
              ),
      ];
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, controller) => SafeArea(
          top: false,
          child: ListView.builder(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.l),
            itemCount: head.length + entries.length,
            itemBuilder: (context, i) {
              if (i < head.length) return head[i];
              final e = entries[i - head.length];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${prettyDate(parseDateKey(e.date))} · ${Status.label(e.status)}',
                  style: text.bodyMedium?.copyWith(
                    fontFeatures: tabularFigures,
                  ),
                ),
                subtitle: Text(
                  '${e.label}${e.units > 1 ? ' · ${e.units} classes' : ''}',
                ),
                trailing: IconButton(
                  tooltip: 'Delete record',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    widget.repo.applyEntries({e.id: null});
                    noticeWithUndo(
                      'Record deleted',
                      () => widget.repo.applyEntries({e.id: e}),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
    },
  );
}
