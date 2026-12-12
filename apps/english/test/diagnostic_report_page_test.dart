import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/domain/diagnostic_report.dart';
import 'package:lelexue_english/ui/diagnostic_report_page.dart';

DiagnosticReportPage _page({bool early = false, int secs = 190}) =>
    DiagnosticReportPage(
      where: '目前从「三年级上册」开始',
      next: '接下来学：Unit 1 Greetings',
      studySeconds: secs,
      answered: 6,
      stoppedEarly: early,
    );

void main() {
  testWidgets('展示位置、下一步与时长，不含分数', (t) async {
    await t.pumpWidget(
      MaterialApp(home: DiagnosticReportPageView(page: _page())),
    );
    expect(find.text('目前从「三年级上册」开始'), findsOneWidget);
    expect(find.text('接下来学：Unit 1 Greetings'), findsOneWidget);
    expect(find.text('已学习 3 分钟'), findsOneWidget);
    expect(find.textContaining('分数'), findsNothing);
    expect(find.byKey(const Key('report-early')), findsNothing);
  });

  testWidgets('中途结束时提示仅供参考', (t) async {
    await t.pumpWidget(
      MaterialApp(home: DiagnosticReportPageView(page: _page(early: true))),
    );
    expect(find.byKey(const Key('report-early')), findsOneWidget);
  });
}
