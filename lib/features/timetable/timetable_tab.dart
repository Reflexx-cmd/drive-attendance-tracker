import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/schedule.dart';
import '../../data/workspace_data.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_list.dart';
import '../../widgets/section_label.dart';
import 'subject_form.dart';

/// Weekly schedule. Day view for one day, Week view for the whole grid.
/// Session types have their own colors. Full names live here only.
class TimetableTab extends StatefulWidget {
  const TimetableTab({
    super.key,
    required this.data,
    required this.repo,
    required this.onAddSubject,
  });
  final WorkspaceData data;
  final AttendanceRepository repo;
  final VoidCallback onAddSubject;

  @override
  State<TimetableTab> createState() => _TimetableTabState();
}

class _TimetableTabState extends State<TimetableTab> {
  bool _week = false;
  int _day = DateTime.now().weekday;

  void _edit(Subject subject) => openSubjectForm(
    context,
    widget.repo,
    profile: widget.data.profile,
    existing: widget.data.subjects,
    original: subject,
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data.active.isEmpty && data.archived.isEmpty) {
      return EmptyState(
        icon: Icons.calendar_view_week_outlined,
        message: 'Your timetable is empty.',
        actionLabel: 'Add subject',
        onAction: widget.onAddSubject,
      );
    }
    final days = [
      for (var d = 1; d <= 7; d++)
        if (data.profile.ruleFor(d).enabled) d,
    ];
    final day = days.contains(_day) ? _day : days.first;
    final types = {
      for (final s in data.active)
        for (final x in s.sessions) x.type,
    }.toList()..sort();
    return PageList(
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Day')),
              ButtonSegment(value: true, label: Text('Week')),
            ],
            selected: {_week},
            onSelectionChanged: (s) => setState(() => _week = s.first),
          ),
        ),
        const SizedBox(height: Space.m),
        if (_week)
          _WeekGrid(subjects: data.active, days: days, onTap: _edit)
        else ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final d in days)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.s),
                    child: ChoiceChip(
                      label: Text(weekdayShort[d - 1]),
                      selected: day == d,
                      onSelected: (_) => setState(() => _day = d),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.m),
          ..._dayList(context, data, day),
        ],
        if (types.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          _Legend(types: types),
        ],
        if (data.active.isNotEmpty) ...[
          const SectionLabel('Subjects'),
          _NameTable(subjects: data.active, onTap: _edit),
        ],
        if (data.archived.isNotEmpty)
          ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: EdgeInsets.zero,
            title: Text('Archived (${data.archived.length})'),
            children: [
              for (final s in data.archived)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.name),
                  subtitle: Text(
                    s.displayFull,
                  ),
                  trailing: TextButton(
                    onPressed: () => widget.repo.setArchived(s, false),
                    child: const Text('Restore'),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  List<Widget> _dayList(BuildContext context, WorkspaceData data, int day) {
    final slots = [
      for (final s in data.active)
        for (final session in s.sessions.where((x) => x.day == day))
          Slot(s, session),
    ]..sort((a, b) => a.session.start.compareTo(b.session.start));
    if (slots.isEmpty) {
      return [
        SizedBox(
          height: 200,
          child: EmptyState(
            icon: Icons.free_breakfast_outlined,
            message: 'No classes on ${weekdayNames[day - 1]}.',
          ),
        ),
      ];
    }
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return [
      for (final slot in slots)
        Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _edit(slot.subject),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(
                    color: typeTone(context, slot.session.type).fg,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.m + 4,
                    Space.m,
                    Space.m,
                    Space.m,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 76,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clockText(slot.session.start),
                              style: text.titleSmall?.copyWith(
                                fontFeatures: tabularFigures,
                              ),
                            ),
                            Text(
                              clockText(slot.session.end),
                              style: text.bodySmall?.copyWith(
                                color: muted,
                                fontFeatures: tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.subject.name,
                              style: text.titleMedium,
                            ),
                            Text(
                              slot.subject.displayFull,
                              style: text.bodySmall?.copyWith(color: muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      Flexible(
                        flex: 0,
                        child: _TypeChip(
                          type: slot.session.type,
                          units: slot.session.units,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.type, required this.units});
  final String type;
  final int units;

  @override
  Widget build(BuildContext context) {
    final tone = typeTone(context, type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        units > 1 ? '$type · $units' : type,
        style: TextStyle(
          color: tone.fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: tabularFigures,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.types});
  final List<String> types;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.s,
    runSpacing: Space.s,
    children: [for (final t in types) _TypeChip(type: t, units: 1)],
  );
}

/// Short name to full name. The only place full names appear.
class _NameTable extends StatelessWidget {
  const _NameTable({required this.subjects, required this.onTap});
  final List<Subject> subjects;
  final void Function(Subject) onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < subjects.length; i++) ...[
            if (i > 0) const Divider(),
            InkWell(
              onTap: () => onTap(subjects[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.m,
                  vertical: Space.s + 2,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 68,
                        maxWidth: 92,
                      ),
                      child: Text(
                        subjects[i].name,
                        style: text.titleSmall,
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        subjects[i].displayFull,
                        style: text.bodyMedium?.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Days are rows, time slots are columns. Cells take the color of the
/// session type. The day column stays in place while times scroll.
class _WeekGrid extends StatelessWidget {
  const _WeekGrid({
    required this.subjects,
    required this.days,
    required this.onTap,
  });
  final List<Subject> subjects;
  final List<int> days;
  final void Function(Subject) onTap;

  static const _dayWidth = 46.0, _headHeight = 52.0, _rowHeight = 84.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final slots = [
      for (final s in subjects)
        for (final x in s.sessions)
          if (days.contains(x.day)) Slot(s, x),
    ];
    final times = {
      for (final s in slots) (s.session.start, s.session.end),
    }.toList()..sort((a, b) {
      final byStart = a.$1.compareTo(b.$1);
      return byStart != 0 ? byStart : a.$2.compareTo(b.$2);
    });
    if (times.isEmpty) {
      return const SizedBox(
        height: 160,
        child: EmptyState(
          icon: Icons.grid_view_outlined,
          message: 'No sessions yet.',
        ),
      );
    }
    final border = TableBorder.all(color: scheme.outlineVariant, width: 0.6);
    return LayoutBuilder(
      builder: (context, box) {
        final fit = (box.maxWidth - _dayWidth) / times.length;
        final column = fit < 108 ? 108.0 : fit;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Table(
                border: border,
                columnWidths: const {0: FixedColumnWidth(_dayWidth)},
                children: [
                  const TableRow(
                    children: [SizedBox(height: _headHeight)],
                  ),
                  for (final d in days)
                    TableRow(
                      children: [
                        SizedBox(
                          height: _rowHeight,
                          child: Center(
                            child: Text(
                              weekdayShort[d - 1],
                              style: text.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Table(
                    border: border,
                    defaultColumnWidth: FixedColumnWidth(column),
                    children: [
                      TableRow(
                        children: [
                          for (final t in times)
                            SizedBox(
                              height: _headHeight,
                              child: Center(
                                child: Text(
                                  '${clockText(t.$1)}\n${clockText(t.$2)}',
                                  textAlign: TextAlign.center,
                                  style: text.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: tabularFigures,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      for (final d in days)
                        TableRow(
                          children: [
                            for (final t in times)
                              _cell(
                                context,
                                column,
                                slots
                                    .where(
                                      (s) =>
                                          s.session.day == d &&
                                          s.session.start == t.$1 &&
                                          s.session.end == t.$2,
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cell(BuildContext context, double column, List<Slot> here) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: _rowHeight,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          children: [
            for (final slot in here)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: here.length > 1 ? 2 : 0),
                  child: Material(
                    color: typeTone(context, slot.session.type).bg,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onTap(slot.subject),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Center(
                          // Shrinks the text a little instead of cutting it.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: column - 14,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    slot.subject.name,
                                    textAlign: TextAlign.center,
                                    style: text.labelMedium?.copyWith(
                                      color: typeTone(
                                        context,
                                        slot.session.type,
                                      ).fg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (here.length == 1)
                                    Text(
                                      slot.session.type,
                                      style: text.labelSmall?.copyWith(
                                        color: typeTone(
                                          context,
                                          slot.session.type,
                                        ).fg.withValues(alpha: 0.85),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
