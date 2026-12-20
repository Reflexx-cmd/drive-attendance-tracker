import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/account.dart';
import '../../widgets/theme_toggle.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(actions: const [ThemeToggle()]),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListenableBuilder(
                listenable: auth,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(Space.m),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.fact_check_rounded,
                          size: 32,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.l),
                    Text(
                      'Your schedule.\nYour attendance.',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: Space.m),
                    Text(
                      'Your data lives in your own Google Drive, in a hidden '
                      'folder only this app can open. No other account and '
                      'no password to remember.',
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (auth.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.m),
                        child: Text(
                          auth.error!,
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    const SizedBox(height: Space.l),
                    FilledButton.icon(
                      onPressed: auth.busy ? null : auth.signIn,
                      icon: const Icon(Icons.login),
                      label: Text(
                        auth.busy ? 'Connecting…' : 'Continue with Google',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
