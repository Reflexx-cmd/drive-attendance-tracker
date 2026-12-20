import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/guide.dart';
import '../../widgets/page_list.dart';

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('User guide')),
    body: PageList(
      children: [
        for (final topic in guideTopics)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              childrenPadding: const EdgeInsets.fromLTRB(
                Space.m,
                0,
                Space.m,
                Space.m,
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(topic.title),
              subtitle: Text(topic.summary),
              children: [
                for (final step in topic.steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7, right: Space.s),
                          child: Icon(Icons.circle, size: 5),
                        ),
                        Expanded(child: Text(step)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}
