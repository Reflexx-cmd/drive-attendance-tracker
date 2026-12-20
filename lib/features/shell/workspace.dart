import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/account.dart';
import '../../data/drive_gateway.dart';
import '../../data/marker.dart';
import '../../data/repository.dart';
import '../../data/workspace_data.dart';
import '../../widgets/theme_toggle.dart';
import '../pending/pending_tab.dart';
import '../settings/settings_tab.dart';
import '../subjects/subjects_tab.dart';
import '../timetable/subject_form.dart';
import '../timetable/timetable_tab.dart';
import '../today/today_tab.dart';

/// Signed-in shell: opens the saved data at once, then shows the five tabs.
class Workspace extends StatefulWidget {
  const Workspace({
    super.key,
    required this.account,
    required this.auth,
    required this.prefs,
    this.gateway,
  });
  final Account account;
  final AuthController auth;
  final SharedPreferences prefs;

  /// Replaces Google Drive. Used by tests.
  final DriveGateway? gateway;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> with WidgetsBindingObserver {
  static const _titles = ['Today', 'Pending', 'Subjects', 'Timetable', 'Settings'];

  late final repo = AttendanceRepository(
    accountId: widget.account.id,
    prefs: widget.prefs,
    gateway: widget.gateway ?? GoogleDriveGateway(widget.auth.accessToken),
    canSync: () => !widget.auth.silentPending,
  );
  late final ValueNotifier<WorkspaceData?> data = repo.data;
  StreamSubscription<String>? _errors;
  int _tab = 0;
  late bool _connected = widget.auth.connected;
  late bool _silent = widget.auth.silentPending;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.auth.addListener(_onAuth);
    _errors = repo.errors.stream.listen(notice);
    repo.start();
  }

  /// Returning users open the app before Google sign-in is restored. Sync
  /// once it is: when it connects, or when it ends without a connection
  /// (then the sync fails and shows OFFLINE, which is the truth).
  void _onAuth() {
    final connected = widget.auth.connected;
    final settled = _silent && !widget.auth.silentPending;
    final justConnected = connected && !_connected;
    _silent = widget.auth.silentPending;
    _connected = connected;
    if (justConnected || settled) unawaited(repo.syncNow());
  }

  @override
  void dispose() {
    widget.auth.removeListener(_onAuth);
    WidgetsBinding.instance.removeObserver(this);
    _errors?.cancel();
    repo.dispose();
    super.dispose();
  }

  /// Saves to Drive when the app goes to the background with changes
  /// waiting, and checks for changes from other phones when it comes back.
  /// The short `inactive` and `hidden` states do not sync.
  /// Coming back also rebuilds the screen data, so a new calendar day (or
  /// a class that ended meanwhile) updates the Pending list.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      repo.refresh();
      unawaited(repo.syncNow());
    } else if (state == AppLifecycleState.paused && repo.hasUnsynced) {
      unawaited(repo.syncNow());
    }
  }

  void _addSubject(WorkspaceData d) => openSubjectForm(
    context,
    repo,
    profile: d.profile,
    existing: d.subjects,
  );

  Future<void> _signOut() async {
    if (repo.hasUnsynced) {
      notice('Some changes are not backed up yet. Tap Sync and wait.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your data stays safe in your Google Drive. '
          'It comes back when you sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await repo.wipeLocal();
    await widget.auth.signOut();
  }

  /// Minimalist header: active section title, compact tappable sync pill, theme toggle.
  PreferredSizeWidget _header(WorkspaceData d) {
    final scheme = Theme.of(context).colorScheme;
    final (dot, status) = switch (d.sync) {
      SyncState.off => (scheme.outline, 'LOCAL'),
      SyncState.pending || SyncState.syncing => (
        Health.edge.color(context),
        'SYNCING…',
      ),
      SyncState.offline => (Health.risk.color(context), 'OFFLINE'),
      SyncState.synced => (
        Health.safe.color(context),
        d.lastSynced == null ? 'SYNCED' : clock12(d.lastSynced!.toLocal()),
      ),
    };
    final canSync = d.sync != SyncState.off;
    return PreferredSize(
      preferredSize: Size.fromHeight(56 + MediaQuery.paddingOf(context).top),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _titles[_tab],
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Tooltip(
                    message: canSync
                        ? 'Tap to sync with Google Drive'
                        : 'Local storage only',
                    child: Material(
                      color: scheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: canSync
                            ? () => repo.syncNow(manual: true)
                            : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: dot,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  status,
                                  style: monoStyle(
                                    size: 10,
                                    weight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                if (canSync) ...[
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.sync,
                                    size: 13,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const ThemeToggle(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<NavigationDestination> _destinations(WorkspaceData d) => [
    const NavigationDestination(
      icon: Icon(Icons.calendar_today_outlined),
      selectedIcon: Icon(Icons.calendar_today),
      label: 'TODAY',
    ),
    NavigationDestination(
      icon: Badge(
        isLabelVisible: d.pendingCount > 0,
        label: Text('${d.pendingCount}'),
        child: const Icon(Icons.schedule_outlined),
      ),
      selectedIcon: const Icon(Icons.schedule),
      label: 'PENDING',
    ),
    const NavigationDestination(
      icon: Icon(Icons.school_outlined),
      selectedIcon: Icon(Icons.school),
      label: 'SUBJECTS',
    ),
    const NavigationDestination(
      icon: Icon(Icons.calendar_view_week_outlined),
      selectedIcon: Icon(Icons.calendar_view_week),
      label: 'TIMETABLE',
    ),
    const NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'SETTINGS',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<WorkspaceData?>(
      valueListenable: data,
      builder: (context, d, _) {
        if (d == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final marker = Marker(repo, d.entryById);
        void addSubject() => _addSubject(d);
        final pages = IndexedStack(
          index: _tab,
          children: [
            TodayTab(
              data: d,
              marker: marker,
              repo: repo,
              onAddSubject: addSubject,
            ),
            PendingTab(data: d, marker: marker),
            SubjectsTab(
              data: d,
              source: data,
              repo: repo,
              onAddSubject: addSubject,
            ),
            TimetableTab(data: d, repo: repo, onAddSubject: addSubject),
            SettingsTab(
              data: d,
              source: data,
              repo: repo,
              auth: widget.auth,
              email: widget.account.email,
              onSignOut: _signOut,
            ),
          ],
        );
        final destinations = _destinations(d);
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 900;
            return Scaffold(
              appBar: _header(d),
              floatingActionButton: _tab == 2 && d.active.isNotEmpty
                  ? FloatingActionButton.extended(
                      onPressed: addSubject,
                      icon: const Icon(Icons.add),
                      label: const Text('Add subject'),
                    )
                  : null,
              body: wide
                  ? Row(
                      children: [
                        NavigationRail(
                          selectedIndex: _tab,
                          onDestinationSelected: (i) =>
                              setState(() => _tab = i),
                          labelType: NavigationRailLabelType.all,
                          destinations: [
                            for (final x in destinations)
                              NavigationRailDestination(
                                icon: x.icon,
                                selectedIcon: x.selectedIcon,
                                label: Text(x.label),
                              ),
                          ],
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: pages),
                      ],
                    )
                  : pages,
              bottomNavigationBar: wide
                  ? null
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: NavigationBar(
                        selectedIndex: _tab,
                        onDestinationSelected: (i) =>
                            setState(() => _tab = i),
                        destinations: destinations,
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}
