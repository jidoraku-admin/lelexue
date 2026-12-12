import 'package:material_ui/material_ui.dart';

import '../data/progress_store.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/parent_overview.dart';

/// 读取所有单元的家长概览（来自本机进度）。
Future<List<ParentOverview>> loadParentOverviews() async {
  final entries = await const UnitIndex().load();
  final out = <ParentOverview>[];
  for (final e in entries) {
    final unit = await const UnitRepository().load(e.assetPath);
    final progress = await ProgressStore(unitCode: unit.code).load();
    out.add(ParentOverview.of(unit, progress));
  }
  return out;
}

/// 家长基础视图（WBS 18.1，EN-T-095，#909）：
/// 每个单元的掌握情况、验收结果与待补救知识点。仅应用内展示，
/// 不打分、不排名。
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
      appBar: AppBar(title: const Text('学习情况（家长）')),
      body: FutureBuilder<List<ParentOverview>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('暂时无法读取学习情况'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [for (final o in snap.data!) _OverviewCard(o)],
          );
        },
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard(this.o);
  final ParentOverview o;

  @override
  Widget build(BuildContext context) {
    final attempts = o.acceptanceAttempts > 0
        ? '（已验收 ${o.acceptanceAttempts} 次）'
        : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(o.unitTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('已掌握 ${o.knowledgeMastered}/${o.knowledgeTotal} 个知识点'),
            Text('星星 ${o.starsEarned}/${o.starsTotal}'),
            Text('验收：${o.acceptanceLabel}$attempts'),
            if (o.weakPoints.isNotEmpty)
              Text('需要补救：${o.weakPoints.join('、')}'),
          ],
        ),
      ),
    );
  }
}
