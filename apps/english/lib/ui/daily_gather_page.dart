import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../feedback_entry.dart';

import '../domain/daily_gather.dart';

/// 今日集结页（features §5；game-design §3 第 1 步）：今天要学的据点、需要复习的据点、一句吐槽。
///
/// 只展示 [DailyGather] 的内容，不改变进度；「开始」返回单元地图，由学生在地图上进入据点。
class DailyGatherPage extends StatelessWidget {
  const DailyGatherPage({
    super.key,
    required this.unitCode,
    required this.gather,
  });

  final String unitCode;
  final DailyGather gather;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('今日集结 · $unitCode'),
        actions: [englishReportButton(gameId: 'daily_gather', unit: unitCode)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LxCard(
            child: ListTile(
              leading: const Icon(Icons.campaign),
              title: Text(
                gather.headline,
                key: const ValueKey('gather-headline'),
              ),
              subtitle: Text(gather.quip, key: const ValueKey('gather-quip')),
            ),
          ),
          const SizedBox(height: 12),
          Text('今天要学的内容', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (gather.learnPoints.isEmpty)
            const LxEmptyState(
              key: ValueKey('gather-learn-empty'),
              message: '今天没有新的据点。',
            )
          else
            for (final s in gather.learnPoints)
              LxCard(
                child: ListTile(
                  key: ValueKey<String>('gather-learn-${s.point.id}'),
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(s.point.name),
                  subtitle: Text(s.point.pattern),
                  trailing: Text(s.label),
                ),
              ),
          const SizedBox(height: 12),
          Text('需要复习的据点', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (gather.reviewPointNames.isEmpty)
            const LxEmptyState(
              key: ValueKey('gather-review-empty'),
              message: '今天没有需要复习的据点。',
            )
          else
            for (final name in gather.reviewPointNames)
              LxCard(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(name),
                ),
              ),
          const SizedBox(height: 24),
          LxButton.primary(
            key: const ValueKey('gather-start'),
            label: '开始今天的学习',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
