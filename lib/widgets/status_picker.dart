import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// Present / Absent / Cancel as one inline segmented control.
/// Tapping the chosen one clears it.
class StatusPicker extends StatelessWidget {
  const StatusPicker({super.key, required this.status, required this.onChanged});
  final String? status;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          for (final value in [Status.present, Status.absent, Status.cancelled])
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: value == Status.cancelled ? 0 : 3,
                ),
                child: _Choice(
                  value: value,
                  selected: status == value,
                  onTap: () => onChanged(status == value ? null : value),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.value,
    required this.selected,
    required this.onTap,
  });
  final String value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dot = switch (value) {
      Status.present => Health.safe.color(context),
      Status.absent => Health.risk.color(context),
      _ => Health.edge.color(context),
    };
    final bg = !selected
        ? Colors.transparent
        : dark
        ? dot.withValues(alpha: 0.16)
        : Colors.white;
    final border = !selected
        ? Colors.transparent
        : dark
        ? dot.withValues(alpha: 0.4)
        : dot.withValues(alpha: 0.45);
    final textColor = !selected
        ? scheme.onSurfaceVariant
        : value == Status.present
        ? (dark ? dot : scheme.onSurface)
        : dot;
    final label = selected && value == Status.cancelled
        ? 'Cancelled'
        : value == Status.cancelled
        ? 'Cancel'
        : Status.label(value);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: border),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: Status.label(value),
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
