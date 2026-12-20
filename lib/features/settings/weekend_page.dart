import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../../widgets/page_list.dart';
import '../../widgets/section_label.dart';

/// Rules for one weekend day. Saturday and Sunday each have their own page
/// and their own settings.
class WeekendPage extends StatelessWidget {
  const WeekendPage({
    super.key,
    required this.weekday,
    required this.source,
    required this.repo,
  });
  final int weekday; // 6 Saturday, 7 Sunday
  final ValueListenable<WorkspaceData?> source;
  final AttendanceRepository repo;

  String get _field => weekday == 6 ? 'saturday' : 'sunday';
  String get _name => weekdayNames[weekday - 1];

  void _save(DayRule rule) => repo.saveProfile({_field: rule.toMap()});

  /// Turning a day on starts counting from today, so old weekends do not
  /// all show up in Pending.
  void _toggle(DayRule rule, bool on) => _save(
    on
        ? rule.copyWith(enabled: true, since: dateKey(dayOnly(DateTime.now())))
        : rule.copyWith(enabled: false),
  );

  Future<void> _pickSince(
    BuildContext context,
    DayRule rule,
    DateTime start,
  ) async {
    final today = dayOnly(DateTime.now());
    final current = rule.since == null ? start : parseDateKey(rule.since!);
    final date = await showDatePicker(
      context: context,
      initialDate: current.isAfter(today) ? today : current,
      firstDate: DateTime(2020),
      lastDate: today,
      helpText: 'Count $_name from',
    );
    if (date == null) return;
    _save(rule.copyWith(since: dateKey(dayOnly(date))));
  }

  Future<void> _add(BuildContext context, DayRule rule) async {
    var initial = dayOnly(DateTime.now());
    while (initial.weekday != weekday) {
      initial = initial.add(const Duration(days: 1));
    }
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: initial.add(const Duration(days: 730)),
      helpText: 'Choose a $_name',
      selectableDayPredicate: (d) => d.weekday == weekday,
    );
    if (date == null || !context.mounted) return;
    await _follow(context, rule, dateKey(date));
  }

  Future<void> _follow(BuildContext context, DayRule rule, String key) async {
    final day = await showDialog<int>(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text('${prettyDate(parseDateKey(key))} follows'),
        children: [
          for (var d = 1; d <= 5; d++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, d),
              child: Text(weekdayNames[d - 1]),
            ),
        ],
      ),
    );
    if (day == null) return;
    _save(rule.copyWith(follow: {...rule.follow, key: day}));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<WorkspaceData?>(
    valueListenable: source,
    builder: (context, data, _) {
      final rule = data?.profile.ruleFor(weekday) ?? const DayRule(enabled: false);
      final dates = rule.follow.keys.toList()..sort();
      final muted = Theme.of(context).colorScheme.onSurfaceVariant;
      return Scaffold(
        appBar: AppBar(title: Text(_name)),
        body: PageList(
          children: [
            Card(
              child: SwitchListTile(
                title: Text('Classes on $_name'),
                subtitle: Text(
                  rule.enabled
                      ? 'You can add sessions on $_name.'
                      : '$_name is off. No sessions can be added and none are shown.',
                ),
                value: rule.enabled,
                onChanged: (on) => _toggle(rule, on),
              ),
            ),
            if (rule.enabled) ...[
              const SizedBox(height: Space.s),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: Text('Count $_name from'),
                  subtitle: Text(
                    '${rule.since == null ? '${prettyDate(data?.start ?? dayOnly(DateTime.now()))} (start date)' : prettyDate(parseDateKey(rule.since!))}\n'
                    'Unmarked ${_name}s before this date stay out of Pending.',
                  ),
                  isThreeLine: true,
                  onTap: () => _pickSince(
                    context,
                    rule,
                    data?.start ?? dayOnly(DateTime.now()),
                  ),
                ),
              ),
              const SectionLabel('Special dates'),
              Text(
                'Pick a $_name and the weekday whose timetable it follows. Example: one $_name that runs as a Monday.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: Space.m),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: () => _add(context, rule),
                  icon: const Icon(Icons.add),
                  label: Text('Add a $_name'),
                ),
              ),
              const SizedBox(height: Space.m),
              for (final key in dates)
                Card(
                  child: ListTile(
                    onTap: () => _follow(context, rule, key),
                    title: Text(prettyDate(parseDateKey(key))),
                    subtitle: Text(
                      'Follows ${weekdayNames[rule.follow[key]! - 1]}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _save(
                        rule.copyWith(
                          follow: {
                            for (final e in rule.follow.entries)
                              if (e.key != key) e.key: e.value,
                          },
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );
}
