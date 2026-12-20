import 'package:material_ui/material_ui.dart';

enum _DayAction { present, cancel, extra }

/// Overflow menu for one day: whole-day actions and extra classes.
class DayMenu extends StatelessWidget {
  const DayMenu({
    super.key,
    this.onPresentUnmarked,
    required this.onCancelDay,
    this.onExtraClass,
  });
  final VoidCallback? onPresentUnmarked;
  final VoidCallback onCancelDay;
  final VoidCallback? onExtraClass;

  @override
  Widget build(BuildContext context) => PopupMenuButton<_DayAction>(
    tooltip: 'Day actions',
    onSelected: (action) {
      switch (action) {
        case _DayAction.present:
          onPresentUnmarked?.call();
        case _DayAction.cancel:
          onCancelDay();
        case _DayAction.extra:
          onExtraClass?.call();
      }
    },
    itemBuilder: (_) => [
      if (onPresentUnmarked != null)
        const PopupMenuItem(
          value: _DayAction.present,
          child: Text('Mark unmarked as present'),
        ),
      const PopupMenuItem(
        value: _DayAction.cancel,
        child: Text('Mark whole day cancelled'),
      ),
      if (onExtraClass != null)
        const PopupMenuItem(
          value: _DayAction.extra,
          child: Text('Add extra class'),
        ),
    ],
  );
}
