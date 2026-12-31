import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'lx_loading_view.dart';
import '../data/progress_store.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/parent_overview.dart';

/// 读取所有单元的家长概览（WBS 18.1，EN-T-095）。
Future<List<ParentOverview>> loadParentOverviews() async {
  final entries = await const UnitIndex().load();
  final out = <ParentOverview>[];
  for (final e in entries) {
    final unit = await UnitRepository().load(e.assetPath);
    final progress = await ProgressStore(unitCode: e.code).load();
    out.add(ParentOverview.of(unit, progress));
  }
  return out;
}

/// 家长基础视图：每个单元的完成情况与验收结果。只在应用内展示。
class ParentOverviewPage extends StatefulWidget {
  const ParentOverviewPage({super.key, this.loader = loadParentOverviews});

  final Future<List<ParentOverview>> Function() loader;

  @override
  State<ParentOverviewPage> createState() => _ParentOverviewPageState();
}

class _ParentOverviewPageState extends State<ParentOverviewPage> {
  late final Future<List<ParentOverview>> _future = widget.loader();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('孩子的学习情况')),
      body: FutureBuilder<List<ParentOverview>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('加载失败，请稍后再试'));
          }
          if (!snapshot.hasData) {
            return const LxLoadingView();
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final o in snapshot.data!) _OverviewCard(overview: o),
            ],
          );
        },
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.overview});

  final ParentOverview overview;

  @override
  Widget build(BuildContext context) {
    final o = overview;
    return LxCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(o.unitTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('已掌握知识点 ${o.knowledgeMastered}/${o.knowledgeTotal}'),
            Text('星星 ${o.starsEarned}/${o.starsTotal}'),
            Text('验收：${o.acceptanceLabel}'),
            if (o.acceptanceAttempts > 0) Text('已验收 ${o.acceptanceAttempts} 次'),
            if (o.weakPoints.isNotEmpty) Text('需要补一补：${o.weakPoints.join('、')}'),
          ],
        ),
      ),
    );
  }
}
