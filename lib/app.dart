import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/format.dart';
import 'core/theme.dart';
import 'core/theme_controller.dart';
import 'data/account.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/workspace.dart';
import 'widgets/theme_fade.dart';

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({
    super.key,
    required this.auth,
    required this.prefs,
    this.failure,
  });
  final AuthController auth;
  final SharedPreferences prefs;

  /// Set when Google sign-in is not set up. Shows help instead of the app.
  final String? failure;

  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  // Built once. buildTheme is costly (fonts, color scheme), so it must not
  // run on every theme switch.
  late final ThemeData _light = buildTheme(Brightness.light);
  late final ThemeData _dark = buildTheme(Brightness.dark);
  late final Widget _home = widget.failure == null
      ? AuthGate(auth: widget.auth, prefs: widget.prefs)
      : _SetupHelp(failure: widget.failure!);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: themeMode,
    builder: (context, mode, _) => MaterialApp(
      title: 'Drive Attendance',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messenger,
      theme: _light,
      darkTheme: _dark,
      themeMode: mode,
      // The theme itself never animates: that rebuilds everything each frame.
      themeAnimationDuration: Duration.zero,
      // The screen fades between themes with one picture, see ThemeFade.
      builder: (context, child) =>
          ThemeFade(key: themeFadeKey, child: child ?? const SizedBox.shrink()),
      home: _home,
    ),
  );
}

class _SetupHelp extends StatelessWidget {
  const _SetupHelp({required this.failure});
  final String failure;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Connect Google')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.l),
            child: SelectableText(
              'Google sign-in is not set up yet.\n\n'
              'Follow "Google Cloud setup" in README.md. In short: enable the '
              'Google Drive API, create a Web client and an Android client in the '
              'Google Cloud console, paste the Web client ID into '
              'lib/config.dart, then restart the app.\n\n$failure',
            ),
          ),
        ),
      ),
    ),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.prefs});
  final AuthController auth;
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: auth,
    builder: (context, _) {
      if (!auth.ready) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final account = auth.account;
      return account == null
          ? LoginScreen(auth: auth)
          : Workspace(
              key: ValueKey(account.id),
              account: account,
              auth: auth,
              prefs: prefs,
            );
    },
  );
}
