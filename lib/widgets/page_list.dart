import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Scrolling page with a readable maximum width on web and tablets.
/// Extra bottom space keeps the last item clear of the button and nav bar.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 104),
        children: children,
      ),
    ),
  );
}
