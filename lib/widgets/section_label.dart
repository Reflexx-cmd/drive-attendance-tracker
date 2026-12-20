import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Small caps heading above a group.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.m, Space.xs, Space.s),
    child: Text(
      text.toUpperCase(),
      style: monoStyle(
        size: 11,
        weight: FontWeight.w600,
        letterSpacing: 0.8,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
