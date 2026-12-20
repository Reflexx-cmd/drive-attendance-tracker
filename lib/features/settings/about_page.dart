import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/page_list.dart';

const _github = 'https://github.com/Reflexx-cmd/';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: PageList(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Drive Attendance', style: text.titleLarge),
                  const SizedBox(height: Space.s),
                  const Text(
                    'Keep your own timetable, mark every class and always know how many you can safely miss. Works for any college and any schedule.',
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.code),
                  title: const Text('GitHub'),
                  subtitle: const SelectableText(_github),
                  trailing: IconButton(
                    tooltip: 'Copy link',
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(text: _github));
                      notice('Link copied.');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
