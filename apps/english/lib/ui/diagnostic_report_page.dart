import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/diagnostic_report.dart';

/// 家长报告第一页（WBS 18.2，EN-T-096）：目前在哪里、接下来学什么、学习时长。
/// 不展示分数与正确率；中途停下或超时时提示结果仅供参考。
class DiagnosticReportPageView extends StatelessWidget {
  const DiagnosticReportPageView({super.key, required this.page});

  final DiagnosticReportPage page;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学习报告')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LxCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(page.where, key: const Key('report-where')),
                const SizedBox(height: 12),
                Text(page.next, key: const Key('report-next')),
                const SizedBox(height: 12),
                Text(
                  '已学习 ${page.studyMinutes} 分钟',
                  key: const Key('report-minutes'),
                ),
                if (page.stoppedEarly) ...[
                  const SizedBox(height: 12),
                  const Text('本次诊断中途结束，结果仅供参考', key: Key('report-early')),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
