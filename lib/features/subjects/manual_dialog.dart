import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';

/// Adds a dated count of classes outside the timetable.
/// Use it for extra classes, or totals carried over from another app.
Future<void> showManualDialog(
  BuildContext context,
  AttendanceRepository repo, {
  required List<Subject> subjects,
  Subject? subject,
  DateTime? date,
  String label = 'Manual',
}) => showDialog<void>(
  context: context,
  builder: (_) => _ManualDialog(
    repo: repo,
    subjects: subjects,
    initial: subject ?? subjects.first,
    date: date ?? dayOnly(DateTime.now()),
    label: label,
  ),
);

class _ManualDialog extends StatefulWidget {
  const _ManualDialog({
    required this.repo,
    required this.subjects,
    required this.initial,
    required this.date,
    required this.label,
  });
  final AttendanceRepository repo;
  final List<Subject> subjects;
  final Subject initial;
  final DateTime date;
  final String label;

  @override
  State<_ManualDialog> createState() => _ManualDialogState();
}

class _ManualDialogState extends State<_ManualDialog> {
  final _count = TextEditingController(text: '1');
  late Subject _subject = widget.initial;
  late DateTime _date = widget.date;
  String _status = Status.present;
  String? _error;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: dayOnly(DateTime.now()),
    );
    if (picked != null) setState(() => _date = dayOnly(picked));
  }

  void _save() {
    final n = int.tryParse(_count.text.trim());
    if (n == null || n < 1 || n > 1000) {
      setState(() => _error = 'Enter 1 to 1000 classes.');
      return;
    }
    final id = widget.repo.newId();
    widget.repo.applyEntries({
      id: Entry(
        id: id,
        subjectId: _subject.id,
        subjectName: _subject.name,
        date: dateKey(_date),
        label: widget.label,
        units: n,
        status: _status,
        manual: true,
      ),
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add classes'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _subject.id,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Subject'),
            items: [
              for (final s in widget.subjects)
                DropdownMenuItem(
                  value: s.id,
                  child: Text(s.name),
                ),
            ],
            onChanged: (id) => setState(
              () => _subject = widget.subjects.firstWhere(
                (s) => s.id == id,
                orElse: () => _subject,
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Status.present, label: Text('Present')),
              ButtonSegment(value: Status.absent, label: Text('Absent')),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _count,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Number of classes',
              errorText: _error,
            ),
          ),
          const SizedBox(height: Space.s),
          TextButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined),
            label: Text(prettyDate(_date)),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Add')),
    ],
  );
}
