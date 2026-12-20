import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_list.dart';
import 'health.dart';
import 'subject_card.dart';
import 'subject_sheet.dart';

/// Every subject with its standing. At-risk subjects come first.
class SubjectsTab extends StatelessWidget {
  const SubjectsTab({
    super.key,
    required this.data,
    required this.source,
    required this.repo,
    required this.onAddSubject,
  });
  final WorkspaceData data;
  final ValueListenable<WorkspaceData?> source;
  final AttendanceRepository repo;
  final VoidCallback onAddSubject;

  static const _order = {
    Health.risk: 0,
    Health.edge: 1,
    Health.safe: 2,
    Health.none: 3,
  };

  @override
  Widget build(BuildContext context) {
    if (data.active.isEmpty) {
      return EmptyState(
        icon: Icons.menu_book_outlined,
        message: 'Add your first subject to start tracking.',
        actionLabel: 'Add subject',
        onAction: onAddSubject,
      );
    }
    final rows = [
      for (final s in data.active)
        (subject: s, stats: AttendanceStats(data.entriesOf(s.id), s.target)),
    ]..sort((a, b) {
        final byHealth = _order[healthOf(a.stats)]!.compareTo(
          _order[healthOf(b.stats)]!,
        );
        if (byHealth != 0) return byHealth;
        return (a.stats.percentage ?? 101).compareTo(b.stats.percentage ?? 101);
      });
    return PageList(
      children: [
        for (final row in rows)
          SubjectCard(
            subject: row.subject,
            profile: data.profile,
            stats: row.stats,
            onTap: () => showSubjectSheet(
              context,
              source: source,
              repo: repo,
              subjectId: row.subject.id,
            ),
          ),
      ],
    );
  }
}
