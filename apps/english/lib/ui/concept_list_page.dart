import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'concept_animation_001_page.dart';
import 'concept_animation_002_page.dart';
import 'concept_animation_003_page.dart';
import 'concept_animation_004_page.dart';
import 'concept_animation_005_page.dart';
import 'concept_animation_006_page.dart';

/// 新学讲解入口（WBS 25.2，EN-T-209）：列出 Unit 1 的 6 个知识点动画讲解。
/// 讲解不计分、可随时跳过与重看。
class ConceptListPage extends StatelessWidget {
  const ConceptListPage({super.key});

  static final List<({String id, String title, Widget Function() build})>
  entries = [
    (id: '001', title: '问候时段', build: () => const ConceptAnimation001Page()),
    (id: '002', title: '告别', build: () => const ConceptAnimation002Page()),
    (id: '003', title: '打招呼', build: () => const ConceptAnimation003Page()),
    (id: '004', title: '询问名字', build: () => const ConceptAnimation004Page()),
    (id: '005', title: '自我介绍', build: () => const ConceptAnimation005Page()),
    (id: '006', title: '互相介绍', build: () => const ConceptAnimation006Page()),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('新学讲解')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final e in entries)
            LxCard(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  key: ValueKey<String>('concept-${e.id}'),
                  leading: const Icon(Icons.movie),
                  title: Text(e.title),
                  subtitle: const Text('动画讲解 · 不计分，可跳过'),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => e.build())),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
