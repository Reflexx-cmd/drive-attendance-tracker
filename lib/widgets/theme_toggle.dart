import 'package:material_ui/material_ui.dart';

import '../core/theme_controller.dart';

/// Sun or moon button. Switches between light and dark at once and saves
/// the choice on this phone.
class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Switch to light theme' : 'Switch to dark theme',
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () {
        setThemeMode(dark ? ThemeMode.light : ThemeMode.dark);
      },
    );
  }
}
