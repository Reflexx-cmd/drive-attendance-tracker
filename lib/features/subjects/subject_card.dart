import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import 'health.dart';

/// Name, weekly load, percent, attended/total, progress with target mark, advice.
class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.profile,
    required this.stats,
    required this.onTap,
  });
  final Subject subject;
  final Profile profile;
  final AttendanceStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final health = healthOf(stats);
    final color = health.color(context);
    final percent = stats.percentage;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject.name,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          weeklySummary(subject, profile),
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        percent == null ? '–' : '${percent.toStringAsFixed(0)}%',
                        style: text.headlineSmall?.copyWith(
                          fontFeatures: tabularFigures,
                        ),
                      ),
                      Text(
                        '${stats.attended}/${stats.total}',
                        style: monoStyle(
                          size: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ((percent ?? 0) / 100).clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        color: color,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                    Positioned(
                      left: (box.maxWidth * subject.target / 100 - 1)
                          .clamp(0.0, box.maxWidth - 2)
                          .toDouble(),
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: scheme.onSurface),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  Icon(health.icon, size: 17, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      adviceOf(stats),
                      style: text.bodyMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Text(
                    'Target ${subject.target}%',
                    style: monoStyle(
                      size: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
