import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/schedule.dart';
import '../../widgets/status_picker.dart';

/// One class with its time, type and the mark buttons.
class SessionTile extends StatelessWidget {
  const SessionTile({
    super.key,
    required this.slot,
    required this.status,
    required this.onChanged,
  });
  final Slot slot;
  final String? status;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = slot.session;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final cancelled = status == Status.cancelled;
    final full = slot.subject.fullName;
    final subtitle = full.isNotEmpty && full != slot.subject.name ? full : null;
    final titleColor = cancelled ? muted : scheme.onSurface;
    return Card(
      color: cancelled
          ? scheme.surfaceContainerHighest.withValues(alpha: 0.45)
          : scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 2,
                    children: [
                      Text(
                        '${clockText(s.start)}–${clockText(s.end)}',
                        style: monoStyle(
                          weight: FontWeight.w600,
                          color: titleColor,
                          decoration: cancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            color: scheme.outline,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Text(
                        s.type.toUpperCase(),
                        style: monoStyle(color: muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                _Tag(units: s.units, status: status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              slot.subject.name,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                height: 1.25,
                color: titleColor,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: monoStyle(color: muted),
              ),
            ],
            const SizedBox(height: 12),
            StatusPicker(status: status, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

/// Right side of the tile header: weight badge, pending or cancelled label.
class _Tag extends StatelessWidget {
  const _Tag({required this.units, required this.status});
  final int units;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (status == Status.cancelled) {
      return Text(
        'CANCELLED',
        style: monoStyle(
          size: 10,
          weight: FontWeight.w700,
          letterSpacing: 0.6,
          color: Health.edge.color(context),
        ),
      );
    }
    if (units > 1) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Text(
          '${units}X',
          style: monoStyle(
            size: 10,
            weight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      );
    }
    if (status == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: scheme.outline,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'PENDING',
            style: monoStyle(size: 10, color: scheme.onSurfaceVariant),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
