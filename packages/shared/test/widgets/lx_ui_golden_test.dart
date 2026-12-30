// S-58-b：v2 组件窄屏 390 golden。基准图在 goldens/ 下；
// 更新基准：flutter test --update-goldens test/widgets/lx_ui_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Future<void> _golden(WidgetTester tester, String name, Widget child,
    {double height = 640}) async {
  await tester.binding.setSurfaceSize(Size(390, height));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: UiTokens.theme(),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 600));
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

Widget _col(List<Widget> children) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final c in children)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
    ],
  );
}

void main() {
  testWidgets('golden 按钮与卡片', (tester) async {
    await _golden(
      tester,
      'buttons_cards',
      _col([
        LxButton.primary(label: '开始', onPressed: () {}),
        LxButton.secondary(label: '再看看', onPressed: () {}),
        LxButton.subject('math', label: '继续', onPressed: () {}),
        const LxButton.primary(label: '禁用', onPressed: null),
        LxIconButton(icon: Icons.person, tooltip: '我', onPressed: () {}),
        const LxCard(child: Text('卡片')),
        SubjectGradientCard(
            subject: 'english',
            name: '英语',
            subtitle: '三年级上册',
            learned: 3,
            total: 10,
            onTap: () {}),
      ]),
      height: 720,
    );
  });

  testWidgets('golden 学科横幅与单元卡', (tester) async {
    await _golden(
      tester,
      'banner_units',
      _col([
        SubjectBanner(
            subject: 'math',
            unitTitle: '分数的初步认识',
            textbookLabel: '人教版三年级上册',
            onPickTextbook: () {},
            onContinue: () {}),
        UnitTile(subject: 'math', title: '加减法', stars: 3, onTap: () {}),
        UnitTile(subject: 'math', title: '分数', current: true, onTap: () {}),
      ]),
    );
  });

  testWidgets('golden 选项与反馈', (tester) async {
    await _golden(
      tester,
      'choice_feedback',
      _col([
        ChoiceTile(subject: 'english', label: 'apple', onTap: () {}),
        const FeedbackSheet.correct(message: '很好'),
        FeedbackSheet.explain(message: '再想想', onContinue: () {}),
      ]),
    );
  });

  testWidgets('golden 结算与空状态与输入框', (tester) async {
    await _golden(
      tester,
      'result_empty_field',
      _col([
        ResultScaffold(
            learnedNames: const ['apple', 'banana'],
            onPrimary: () {},
            onGrowth: () {}),
        LxEmptyState(message: '这里还没有内容', actionLabel: '回首页', onAction: () {}),
        LxTextField(
            controller: TextEditingController(),
            hint: '账号',
            icon: Icons.person),
      ]),
      height: 1000,
    );
  });
}
