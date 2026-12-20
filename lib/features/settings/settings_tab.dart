import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/theme_controller.dart';
import '../../data/account.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../../widgets/page_list.dart';
import '../../widgets/section_label.dart';
import 'about_page.dart';
import 'exclusions_page.dart';
import 'guide_page.dart';
import 'weekend_page.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.data,
    required this.source,
    required this.repo,
    required this.auth,
    required this.email,
    required this.onSignOut,
  });
  final WorkspaceData data;
  final ValueListenable<WorkspaceData?> source;
  final AttendanceRepository repo;
  final AuthController auth;
  final String email;
  final VoidCallback onSignOut;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _pickStart(BuildContext context) async {
    final today = dayOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: data.start.isAfter(today) ? today : data.start,
      firstDate: DateTime(2020),
      lastDate: today,
      helpText: 'Count attendance from',
    );
    if (picked == null) return;
    repo.saveStart(dayOnly(picked));
    notice('Counting from ${prettyDate(picked)}. Earlier records are kept.');
  }

  Future<void> _pickTarget(BuildContext context) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _TargetDialog(initial: data.profile.defaultTarget),
    );
    if (value != null) repo.saveProfile({'defaultTarget': value});
  }

  Widget _weekendTile(BuildContext context, int weekday, DayRule rule) =>
      ListTile(
        leading: const Icon(Icons.weekend_outlined),
        title: Text(weekdayNames[weekday - 1]),
        subtitle: Text(
          !rule.enabled
              ? 'Off'
              : rule.follow.isEmpty
              ? 'On'
              : 'On · ${rule.follow.length} special dates',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(
          context,
          WeekendPage(weekday: weekday, source: source, repo: repo),
        ),
      );

  String _ago(DateTime? time) {
    if (time == null) return 'not yet';
    final gap = DateTime.now().difference(time);
    if (gap.inMinutes < 1) return 'just now';
    if (gap.inHours < 1) return '${gap.inMinutes} min ago';
    if (gap.inDays < 1) return '${gap.inHours} h ago';
    return dayMonth(time);
  }

  Widget _accountAndSyncCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = email.isEmpty
        ? '?'
        : email.substring(0, email.length < 2 ? 1 : 2).toUpperCase();
    final (title, detail) = switch (data.sync) {
      SyncState.off => ('Saved on this phone only', ''),
      SyncState.pending => (
        'Waiting to back up',
        'Last backup ${_ago(data.lastSynced)}',
      ),
      SyncState.syncing => (
        'Backing up…',
        'Last backup ${_ago(data.lastSynced)}',
      ),
      SyncState.synced => (
        'Backed up to Google Drive',
        'Last backup ${_ago(data.lastSynced)}',
      ),
      SyncState.offline => (
        'Not backed up',
        'Changes are safe on this phone. Last backup ${_ago(data.lastSynced)}',
      ),
    };
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) => Card(
        child: Column(
          children: [
            ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: Text(
                  initials,
                  style: monoStyle(
                    size: 12,
                    weight: FontWeight.w700,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
              title: Text(
                email.isEmpty ? 'Signed in' : email,
              ),
              subtitle: const Text('Google Account'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cloud_outlined),
              title: Text(title),
              subtitle: detail.isEmpty ? null : Text(detail),
              trailing: data.sync == SyncState.off
                  ? null
                  : IconButton(
                      tooltip: 'Sync now',
                      icon: const Icon(Icons.sync),
                      onPressed: () => repo.syncNow(manual: true),
                    ),
            ),
            if (!auth.connected && data.sync != SyncState.off) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Reconnect Google Drive'),
                subtitle: Text(
                  auth.error ?? 'Needed to back up from this phone',
                ),
                onTap: auth.busy ? null : auth.signIn,
              ),
            ],
            const Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text('Sign out', style: TextStyle(color: scheme.error)),
              onTap: onSignOut,
            ),
          ],
        ),
      ),
    );
  }

  Widget _appearanceCard(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Space.m),
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeMode,
        builder: (context, mode, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Theme',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: Space.s),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined, size: 16),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined, size: 16),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined, size: 16),
                  label: Text('Dark'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setThemeMode(s.first),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final count = data.profile.exclusions.length;
    return PageList(
      children: [
        const SectionLabel('Account & Drive Sync'),
        _accountAndSyncCard(context),
        const SectionLabel('Schedule Rules'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Count attendance from'),
                subtitle: Text(prettyDate(data.start)),
                onTap: () => _pickStart(context),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Default target'),
                subtitle: Text(
                  '${data.profile.defaultTarget}% for new subjects',
                  style: const TextStyle(fontFeatures: tabularFigures),
                ),
                onTap: () => _pickTarget(context),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.beach_access_outlined),
                title: const Text('Holidays and excluded days'),
                subtitle: Text(count == 0 ? 'None' : '$count added'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _open(context, ExclusionsPage(source: source, repo: repo)),
              ),
              const Divider(),
              _weekendTile(context, 6, data.profile.saturday),
              const Divider(),
              _weekendTile(context, 7, data.profile.sunday),
            ],
          ),
        ),
        const SectionLabel('Appearance'),
        _appearanceCard(context),
        const SectionLabel('Help'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('User guide'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, const GuidePage()),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, const AboutPage()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TargetDialog extends StatefulWidget {
  const _TargetDialog({required this.initial});
  final int initial;
  @override
  State<_TargetDialog> createState() => _TargetDialogState();
}

class _TargetDialogState extends State<_TargetDialog> {
  late double _value = widget.initial.toDouble();

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      'Default target: ${_value.round()}%',
      style: const TextStyle(fontFeatures: tabularFigures),
    ),
    content: Slider(
      value: _value,
      min: 1,
      max: 100,
      divisions: 99,
      label: '${_value.round()}%',
      onChanged: (v) => setState(() => _value = v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _value.round()),
        child: const Text('Save'),
      ),
    ],
  );
}
