import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';

const _presets = ['Lecture', 'Lab', 'Tutorial'];
const _other = 'Other';

/// Bottom sheet to add or edit one session. Returns null when cancelled.
Future<Session?> editSession(
  BuildContext context, {
  required String newId,
  required List<int> allowedDays,
  Session? original,
}) => showModalBottomSheet<Session>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _SessionEditor(
    newId: newId,
    allowedDays: allowedDays,
    original: original,
  ),
);

class _SessionEditor extends StatefulWidget {
  const _SessionEditor({
    required this.newId,
    required this.allowedDays,
    this.original,
  });
  final String newId;
  final List<int> allowedDays;
  final Session? original;

  @override
  State<_SessionEditor> createState() => _SessionEditorState();
}

class _SessionEditorState extends State<_SessionEditor> {
  late int _day = widget.original?.day ?? widget.allowedDays.first;
  late int _units = widget.original?.units ?? 1;
  late int _start = widget.original?.start ?? 540;
  late int _end = widget.original?.end ?? 600;
  late String _kind = widget.original == null
      ? _presets.first
      : _presets.contains(widget.original!.type)
      ? widget.original!.type
      : _other;
  late final _custom = TextEditingController(
    text: _kind == _other ? widget.original?.type : '',
  );
  String? _error;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool start) async {
    final current = start ? _start : _end;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      // Always show AM and PM, whatever the phone clock setting is.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() {
      if (start) {
        _start = t.hour * 60 + t.minute;
      } else {
        _end = t.hour * 60 + t.minute;
      }
    });
  }

  void _save() {
    final type = _kind == _other ? _custom.text.trim() : _kind;
    if (type.isEmpty || type.length > 24) {
      setState(() => _error = 'Enter a type up to 24 characters.');
      return;
    }
    if (_end <= _start) {
      setState(() => _error = 'End time must be after start time.');
      return;
    }
    Navigator.pop(
      context,
      Session(
        id: widget.original?.id ?? widget.newId,
        day: _day,
        type: type,
        units: _units,
        start: _start,
        end: _end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        Space.m,
        0,
        Space.m,
        Space.m + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.original == null ? 'Add session' : 'Edit session',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Space.m),
            DropdownButtonFormField<int>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Day'),
              items: [
                for (var d = 1; d <= 7; d++)
                  if (widget.allowedDays.contains(d) || d == widget.original?.day)
                    DropdownMenuItem(
                      value: d,
                      child: Text(weekdayNames[d - 1]),
                    ),
              ],
              onChanged: (d) => setState(() => _day = d ?? _day),
            ),
            const SizedBox(height: Space.m),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final kind in [..._presets, _other])
                  ChoiceChip(
                    label: Text(kind),
                    selected: _kind == kind,
                    onSelected: (_) => setState(() {
                      _kind = kind;
                      if (kind != _other) _units = kind == 'Lab' ? 2 : 1;
                    }),
                  ),
              ],
            ),
            if (_kind == _other) ...[
              const SizedBox(height: Space.m),
              TextField(
                controller: _custom,
                maxLength: 24,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Type (for example Seminar)',
                ),
              ),
            ],
            const SizedBox(height: Space.m),
            DropdownButtonFormField<int>(
              // initialValue is read once: a new key rebuilds the field when
              // a chip changes the units.
              key: ValueKey(_units),
              initialValue: _units,
              decoration: const InputDecoration(
                labelText: 'Counts as (classes)',
              ),
              items: [
                for (var u = 1; u <= 4; u++)
                  DropdownMenuItem(value: u, child: Text('$u')),
              ],
              onChanged: (u) => setState(() => _units = u ?? _units),
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(true),
                    child: Text(
                      'Start ${clockText(_start)}',
                      style: const TextStyle(fontFeatures: tabularFigures),
                    ),
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(false),
                    child: Text(
                      'End ${clockText(_end)}',
                      style: const TextStyle(fontFeatures: tabularFigures),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: Space.m),
            FilledButton(onPressed: _save, child: const Text('Save session')),
          ],
        ),
      ),
    ),
  );
}
