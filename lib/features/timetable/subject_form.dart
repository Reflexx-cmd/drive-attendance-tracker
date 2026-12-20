import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import 'session_editor.dart';

/// Route to the add or edit page.
/// [existing] is every saved subject, used to block duplicate names.
Route<void> subjectFormRoute(
  AttendanceRepository repo, {
  required Profile profile,
  required List<Subject> existing,
  Subject? original,
}) => MaterialPageRoute<void>(
  fullscreenDialog: true,
  builder: (_) => SubjectFormPage(
    repo: repo,
    profile: profile,
    existing: existing,
    original: original,
  ),
);

Future<void> openSubjectForm(
  BuildContext context,
  AttendanceRepository repo, {
  required Profile profile,
  required List<Subject> existing,
  Subject? original,
}) => Navigator.of(context).push(
  subjectFormRoute(
    repo,
    profile: profile,
    existing: existing,
    original: original,
  ),
);

class SubjectFormPage extends StatefulWidget {
  const SubjectFormPage({
    super.key,
    required this.repo,
    required this.profile,
    required this.existing,
    this.original,
  });
  final AttendanceRepository repo;
  final Profile profile;
  final List<Subject> existing;
  final Subject? original;

  @override
  State<SubjectFormPage> createState() => _SubjectFormPageState();
}

class _SubjectFormPageState extends State<SubjectFormPage> {
  late final _short = TextEditingController(text: widget.original?.name ?? '');
  late final _full = TextEditingController(
    text: widget.original?.displayFull ?? '',
  );
  late double _target =
      (widget.original?.target ?? widget.profile.defaultTarget).toDouble();
  late final List<Session> _sessions = [...?widget.original?.sessions];
  bool _submitted = false;
  String? _sessionError;

  @override
  void dispose() {
    _short.dispose();
    _full.dispose();
    super.dispose();
  }

  bool _taken(String value, String Function(Subject) pick) {
    final v = value.trim().toLowerCase();
    return v.isNotEmpty &&
        widget.existing.any(
          (s) =>
              s.id != widget.original?.id && pick(s).trim().toLowerCase() == v,
        );
  }

  /// Live error text. Duplicates show while typing, blanks after Save.
  String? _shortError() {
    final v = _short.text.trim();
    if (_taken(v, (s) => s.name)) {
      return 'A subject with this short name already exists.';
    }
    if (_submitted && (v.isEmpty || v.length > 16)) {
      return 'Enter a short name up to 16 characters.';
    }
    return null;
  }

  String? _fullError() {
    final v = _full.text.trim();
    if (_taken(v, (s) => s.displayFull)) {
      return 'A subject with this full name already exists.';
    }
    if (_submitted && (v.isEmpty || v.length > 100)) {
      return 'Enter a full name up to 100 characters.';
    }
    return null;
  }

  List<int> get _allowedDays => [
    for (var d = 1; d <= 7; d++)
      if (widget.profile.ruleFor(d).enabled) d,
  ];

  Future<void> _edit([Session? session]) async {
    final result = await editSession(
      context,
      newId: widget.repo.newId(),
      allowedDays: _allowedDays,
      original: session,
    );
    if (result == null) return;
    setState(() {
      final i = _sessions.indexWhere((s) => s.id == result.id);
      if (i >= 0) {
        _sessions[i] = result;
      } else {
        _sessions.add(result);
      }
      _sessionError = null;
    });
  }

  String? _overlap() {
    for (var i = 0; i < _sessions.length; i++) {
      for (var j = i + 1; j < _sessions.length; j++) {
        final a = _sessions[i], b = _sessions[j];
        if (a.day == b.day && a.start < b.end && b.start < a.end) {
          return 'Two sessions overlap on ${weekdayNames[a.day - 1]}.';
        }
      }
    }
    return null;
  }

  /// Non-blocking warnings: sessions that share time with a slot of another
  /// active subject. The person can still save.
  List<String> _conflicts() {
    final others = widget.existing.where(
      (s) => !s.archived && s.id != widget.original?.id,
    );
    final out = <String>[];
    for (final mine in _sessions) {
      for (final other in others) {
        for (final theirs in other.sessions) {
          if (mine.day == theirs.day &&
              mine.start < theirs.end &&
              theirs.start < mine.end) {
            out.add(
              '${weekdayShort[mine.day - 1]} ${clockText(mine.start)}–${clockText(mine.end)} '
              'overlaps ${other.name} (${theirs.type} '
              '${clockText(theirs.start)}–${clockText(theirs.end)})',
            );
          }
        }
      }
    }
    return out;
  }

  Widget _conflictWarning(BuildContext context) {
    final lines = _conflicts();
    if (lines.isEmpty) return const SizedBox.shrink();
    final color = Health.edge.color(context);
    final shown = lines.take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              [
                ...shown,
                if (lines.length > shown.length)
                  'and ${lines.length - shown.length} more',
              ].join('\n'),
              style: TextStyle(color: color, fontFeatures: tabularFigures),
            ),
          ),
        ],
      ),
    );
  }

  void _save() {
    setState(() {
      _submitted = true;
      _sessionError = _sessions.isEmpty
          ? 'Add at least one session.'
          : _sessions.length > 100
          ? 'Use at most 100 sessions.'
          : _overlap();
    });
    if (_shortError() != null || _fullError() != null || _sessionError != null) {
      return;
    }
    widget.repo.saveSubject(
      Subject(
        id: widget.original?.id ?? widget.repo.newId(),
        name: _short.text.trim(),
        fullName: _full.text.trim(),
        target: _target.round(),
        sessions: _sessions,
        archived: widget.original?.archived ?? false,
      ),
    );
    Navigator.pop(context);
  }

  void _archive() {
    widget.repo.setArchived(widget.original!, true);
    Navigator.pop(context);
    notice('Archived. History is kept. Restore it from the Timetable tab.');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sorted = [..._sessions]
      ..sort((a, b) {
        final byDay = a.day.compareTo(b.day);
        return byDay != 0 ? byDay : a.start.compareTo(b.start);
      });
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.original == null ? 'Add subject' : 'Edit subject'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                Space.m,
                Space.m,
                Space.m,
                Space.l + MediaQuery.viewInsetsOf(context).bottom,
              ),
              children: [
                TextField(
                  controller: _short,
                  maxLength: 16,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Short name',
                    helperText: 'Shown in Today, Pending, Subjects and the grid',
                    errorText: _shortError(),
                  ),
                ),
                const SizedBox(height: Space.s),
                TextField(
                  controller: _full,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Full name',
                    helperText: 'Shown only in the Timetable tab',
                    errorText: _fullError(),
                  ),
                ),
                const SizedBox(height: Space.m),
                Text(
                  'Attendance target: ${_target.round()}%',
                  style: text.titleSmall?.copyWith(
                    fontFeatures: tabularFigures,
                  ),
                ),
                Slider(
                  value: _target,
                  min: 1,
                  max: 100,
                  divisions: 99,
                  label: '${_target.round()}%',
                  onChanged: (v) => setState(() => _target = v),
                ),
                const SizedBox(height: Space.m),
                Text('Sessions', style: text.titleMedium),
                const SizedBox(height: Space.s),
                for (final s in sorted)
                  Card(
                    child: ListTile(
                      onTap: () => _edit(s),
                      title: Text(
                        '${weekdayShort[s.day - 1]} · ${clockText(s.start)}–${clockText(s.end)}',
                        style: text.bodyLarge?.copyWith(
                          fontFeatures: tabularFigures,
                        ),
                      ),
                      subtitle: Text(
                        '${s.type}${s.units > 1 ? ' · counts as ${s.units}' : ''}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove session',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => setState(
                          () => _sessions.removeWhere((x) => x.id == s.id),
                        ),
                      ),
                    ),
                  ),
                if (_sessionError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: Text(
                      _sessionError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                _conflictWarning(context),
                OutlinedButton.icon(
                  onPressed: _edit,
                  icon: const Icon(Icons.add),
                  label: const Text('Add session'),
                ),
                if (widget.original != null) ...[
                  const SizedBox(height: Space.l),
                  TextButton.icon(
                    onPressed: _archive,
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Archive subject'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
