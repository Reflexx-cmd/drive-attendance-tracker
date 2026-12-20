import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config.dart';
import 'core/theme_controller.dart';
import 'data/account.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  loadThemeMode(prefs);
  final auth = AuthController(prefs);
  String? failure;
  if (!googleConfigured) {
    failure = 'Missing: googleServerClientId in lib/config.dart';
  } else {
    await auth.start();
    failure = auth.startupError;
  }
  runApp(AttendanceApp(auth: auth, prefs: prefs, failure: failure));
}
