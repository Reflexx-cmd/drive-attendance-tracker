import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_attendance_tracker/app.dart';
import 'package:universal_attendance_tracker/core/theme.dart';
import 'package:universal_attendance_tracker/data/account.dart';
import 'package:universal_attendance_tracker/features/auth/login_screen.dart';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    useWebFonts = false;
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  testWidgets('unconfigured build gives actionable setup screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      AttendanceApp(
        auth: AuthController(prefs),
        prefs: prefs,
        failure: 'Missing client id',
      ),
    );
    expect(find.text('Connect Google'), findsOneWidget);
    expect(find.textContaining('lib/config.dart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login offers one Google button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(auth: AuthController(prefs))),
    );
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
