import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/marker.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/schedule.dart';
import '../../data/workspace_data.dart';
import '../../widgets/day_menu.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/page_list.dart';
import '../subjects/health.dart';
import '../subjects/manual_dialog.dart';
import 'session_tile.dart';

/// Mark classes for one day. Today by default.
class TodayTab extends StatefulWidget {
  const TodayTab({
    super.key,
    required this.data,
    required this.marker,
    required this.repo,
    required this.onAddSubject,
  });
  final WorkspaceData data;
  final Marker marker;
  final AttendanceRepository repo;
  final VoidCallback onAddSubject;

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> with WidgetsBindingObserver {
  DateTime _today = dayOnly(DateTime.now());
  DateTime _picked = dayOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// After midnight the app may still show yesterday as "today". When the
  /// person was looking at that day, move to the new day.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final today = dayOnly(DateTime.now());
    if (today == _today) return;
    setState(() {
      if (_picked == _today) _picked = today;
      _today = today;
    });
  }

  Future<void> _pickDate(DateTime first, DateTime last, DateTime current) async {
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: first,
      lastDate: last,
    );
    if (date != null) setState(() => _picked = dayOnly(date));
  }

  BoxDecoration _box(BuildContext context, {double radius = 12}) {
    final scheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: scheme.outlineVariant),
    );
  }

  /// Semester pace: big percent, status tag, gauge with target tick, counts.
  Widget _pace(BuildContext context, WorkspaceData data) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final ids = data.active.map((s) => s.id).toSet();
    final entries = data.entries.where((e) => ids.contains(e.subjectId));
    final target = data.profile.defaultTarget;
    final stats = AttendanceStats(entries, target);
    final cancelled = entries
        .where((e) => e.status == Status.cancelled)
        .fold<int>(0, (sum, e) => sum + e.units);
    final percent = stats.percentage;
    final health = healthOf(stats);
    final tone = health.color(context);
    final tag = switch (health) {
      Health.none => 'NO DATA',
      Health.safe => 'SAFE TRACK',
      Health.edge => 'ON THE EDGE',
      Health.risk => 'AT RISK',
    };
    Widget count(String n, String label, {Color? color, bool strong = true}) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              n,
              style: monoStyle(
                size: 12,
                weight: strong ? FontWeight.w700 : FontWeight.w600,
                color: color ?? scheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Text(label, style: monoStyle(size: 11, color: muted)),
          ],
        );
    return Container(
      padding: const EdgeInsets.all(Space.m),
      decoration: _box(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SEMESTER PACE',
                      style: monoStyle(
                        weight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      children: [
                        Text(
                          percent == null
                              ? '–'
                              : '${percent.toStringAsFixed(1)}%',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                height: 1.1,
                                fontFeatures: tabularFigures,
                              ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '/ $target% min',
                            style: monoStyle(size: 12, color: muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tone.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(health.icon, size: 12, color: tone),
                    const SizedBox(width: 5),
                    Text(
                      tag,
                      style: monoStyle(
                        size: 10,
                        weight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: tone,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Gauge(percent: percent ?? 0, target: target.toDouble()),
          const SizedBox(height: 16),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              count('${stats.attended}', 'Present'),
              count(
                '${stats.total - stats.attended}',
                'Absent',
                color: Health.risk.color(context),
              ),
              count('${data.pendingCount}', 'Pending'),
              count('$cancelled', 'Cancelled', strong: false, color: muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateBar(
    BuildContext context, {
    required DateTime date,
    required DateTime first,
    required DateTime today,
    required List<Slot> slots,
    required bool showSlots,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final data = widget.data;
    final isToday = date == today;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: _box(context, radius: 10),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous day',
                visualDensity: VisualDensity.compact,
                onPressed: date.isAfter(first)
                    ? () => setState(
                        () => _picked = date.subtract(const Duration(days: 1)),
                      )
                    : null,
                icon: const Icon(Icons.arrow_back_ios_new, size: 16),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _pickDate(first, today, date),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Text(
                          longDate(date),
                          textAlign: TextAlign.center,
                          style: monoStyle(
                            size: 13,
                            weight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (isToday) ...[
                          const SizedBox(height: 2),
                          Text(
                            'TODAY',
                            style: monoStyle(
                              size: 10,
                              weight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next day',
                visualDensity: VisualDensity.compact,
                onPressed: isToday
                    ? null
                    : () => setState(
                        () => _picked = date.add(const Duration(days: 1)),
                      ),
                icon: const Icon(Icons.arrow_forward_ios, size: 16),
              ),
              if (data.active.isNotEmpty && showSlots)
                DayMenu(
                  onCancelDay: () => widget.marker.cancelDay(date, slots),
                ),
            ],
          ),
          if (!isToday)
            TextButton.icon(
              onPressed: () => setState(() => _picked = today),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.today_outlined, size: 16),
              label: Text(
                'BACK TO TODAY',
                style: monoStyle(
                  size: 11,
                  weight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: scheme.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _extraClass(DateTime date) => showManualDialog(
    context,
    widget.repo,
    subjects: widget.data.active,
    date: date,
    label: 'Extra class',
  );

  Widget _quickActions(
    BuildContext context, {
    required DateTime date,
    required List<Slot> slots,
    required bool canMark,
  }) {
    final scheme = Theme.of(context).colorScheme;
    Widget button(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      Color? iconColor,
    }) => Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          backgroundColor: scheme.surfaceContainerLow,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: onTap == null ? null : iconColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: monoStyle(size: 11, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        button(
          Icons.done_all,
          'MARK ALL PRESENT',
          canMark ? () => widget.marker.presentUnmarked(date, slots) : null,
          iconColor: Health.safe.color(context),
        ),
        const SizedBox(width: Space.s),
        button(Icons.add, 'EXTRA CLASS', () => _extraClass(date)),
      ],
    );
  }

  Widget _scheduleHeader(BuildContext context, int units) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Text(
        'DAY SCHEDULE ($units ${units == 1 ? 'UNIT' : 'UNITS'})',
        style: monoStyle(
          weight: FontWeight.w600,
          letterSpacing: 0.8,
          color: muted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final today = dayOnly(DateTime.now());
    final first = data.start.isAfter(today) ? today : data.start;
    var date = _picked.isAfter(today) ? today : _picked;
    if (date.isBefore(first)) date = first;
    final slots = slotsOn(date, data.subjects, profile: data.profile);
    final holiday = data.profile.exclusionFor(date);
    final hasSubjects = data.active.isNotEmpty;
    final showSlots =
        hasSubjects &&
        holiday == null &&
        data.profile.ruleFor(date.weekday).enabled &&
        slots.isNotEmpty;
    final units = slots.fold<int>(0, (sum, s) => sum + s.session.units);
    return PageList(
      children: [
        if (hasSubjects) ...[_pace(context, data), const SizedBox(height: 14)],
        _dateBar(
          context,
          date: date,
          first: first,
          today: today,
          slots: slots,
          showSlots: showSlots,
        ),
        if (hasSubjects) ...[
          const SizedBox(height: Space.s),
          _quickActions(
            context,
            date: date,
            slots: slots,
            canMark: showSlots,
          ),
        ],
        const SizedBox(height: Space.s),
        if (!hasSubjects)
          SizedBox(
            height: 320,
            child: EmptyState(
              icon: Icons.menu_book_outlined,
              message: 'No subjects yet.',
              actionLabel: 'Add subject',
              onAction: widget.onAddSubject,
            ),
          )
        else if (holiday != null)
          SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.beach_access_outlined,
              message: holiday.reason.isEmpty
                  ? 'Excluded day.'
                  : 'Excluded: ${holiday.reason}',
            ),
          )
        else if (!data.profile.ruleFor(date.weekday).enabled)
          SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.weekend_outlined,
              message:
                  '${weekdayNames[date.weekday - 1]} is off. Turn it on in Settings.',
            ),
          )
        else if (slots.isEmpty)
          SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.free_breakfast_outlined,
              message: 'No classes on ${weekdayNames[date.weekday - 1]}.',
            ),
          )
        else ...[
          _scheduleHeader(context, units),
          const SizedBox(height: Space.s),
          for (final slot in slots)
            SessionTile(
              slot: slot,
              status: data.entryById[entryId(date, slot.session)]?.status,
              onChanged: (status) => widget.marker.set(date, slot, status),
            ),
        ],
      ],
    );
  }
}

/// Linear gauge with a tick and label at the target percent.
class _Gauge extends StatelessWidget {
  const _Gauge({required this.percent, required this.target});
  final double percent, target;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final fill = percent.clamp(0, 100).toDouble() / 100 * w;
        final tick = target.clamp(0, 100).toDouble() / 100 * w;
        const labelW = 56.0;
        final labelLeft = (tick - labelW / 2).clamp(0.0, w - labelW);
        return SizedBox(
          height: 32,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 6,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                width: fill,
                top: 6,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: tick - 0.75,
                top: 0,
                width: 1.5,
                height: 20,
                child: ColoredBox(color: scheme.onSurface),
              ),
              Positioned(
                left: labelLeft,
                width: labelW,
                top: 21,
                child: Text(
                  '${target.toStringAsFixed(0)}% REQ',
                  textAlign: TextAlign.center,
                  style: monoStyle(
                    size: 9,
                    weight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
