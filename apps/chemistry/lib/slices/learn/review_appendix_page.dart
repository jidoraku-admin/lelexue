import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/appendix_review_loader.dart';
import '../report_entry.dart';

/// 复习与提高入口（C-IN-46）：第 5–7 单元「整理与提升」知识结构 + 附录Ⅰ 仪器图鉴。
/// 纯展示，不计分；文字均为自写概括，不含教材原文。
class ReviewAppendixPage extends StatelessWidget {
  const ReviewAppendixPage({
    super.key,
    required this.reviews,
    required this.instruments,
  });

  final List<UnitReview> reviews;
  final List<AppendixInstrument> instruments;

  static const _bold = TextStyle(
    fontWeight: FontWeight.bold,
    color: LxColors.text,
  );
  static const _body = TextStyle(color: LxColors.text);

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: '复习与提高',
      report: ChemReportButton(targetId: '复习与提高'),
      phase: 0,
      onClose: () => Navigator.of(context).maybePop(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final u in reviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LxCard(
                key: Key('review-unit-${u.unit}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${u.title}（${u.page}）', style: _bold),
                    for (final n in u.nodes)
                      Text('· ${n.label}：${n.summary}', style: _body),
                  ],
                ),
              ),
            ),
          const Text('仪器图鉴', style: _bold),
          for (final i in instruments)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LxCard(
                key: Key('instrument-${i.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i.name}（${i.page}）', style: _bold),
                    Text('用途：${i.use}', style: _body),
                    Text('注意：${i.caution}', style: _body),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
