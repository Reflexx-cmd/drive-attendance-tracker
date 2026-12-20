import '../../core/theme.dart';
import '../../data/models.dart';

Health healthOf(AttendanceStats s) {
  if (s.total == 0) return Health.none;
  final recovery = s.recoveryUnits;
  if (recovery == null || recovery > 0) return Health.risk;
  return s.safeUnits == 0 ? Health.edge : Health.safe;
}

String _classes(int n) => '$n ${n == 1 ? 'class' : 'classes'}';

/// One short line: what the student should do next.
String adviceOf(AttendanceStats s) {
  if (s.total == 0) return 'No classes marked yet';
  final recovery = s.recoveryUnits;
  if (recovery == null) return 'Attend every class';
  if (recovery > 0) return 'Attend next ${_classes(recovery)}';
  if (s.safeUnits == 0) return 'On target. Do not miss';
  return 'Can miss ${_classes(s.safeUnits)}';
}

/// `3 Lectures · 1 Lab per week`. Sessions on a day that is switched off
/// are not counted.
String weeklySummary(Subject subject, Profile profile) {
  final counts = <String, int>{};
  for (final s in subject.sessions.where((s) => profile.ruleFor(s.day).enabled)) {
    counts[s.type] = (counts[s.type] ?? 0) + 1;
  }
  if (counts.isEmpty) return 'No active sessions';
  final parts = [
    for (final e in counts.entries)
      '${e.value} ${e.key}${e.value == 1 ? '' : 's'}',
  ];
  return '${parts.join(' · ')} per week';
}
