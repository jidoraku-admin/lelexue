// S-76-h：五科学页（ExplainPlayer 文字讲解，内容少）在 390×844 与 1280×800 的居中截图。
// 更新基准：flutter test --update-goldens test/widgets/lx_centered_scroll_subjects_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  const subjects = ['english', 'math', 'chinese', 'physics', 'chemistry'];
  final lesson = ExplainManifest.tryFromJson(explainSampleManifest)!.lessons[0];
  for (final s in subjects) {
    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      final w = size.width.toInt();
      testWidgets('golden 学页居中 $s $w', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: UiTokens.theme(),
          home: LessonScaffold(
            subject: s,
            title: '学习',
            onClose: () {},
            body: Column(children: [
              Expanded(
                child: ExplainPlayer(
                    lesson: lesson,
                    backendFactory: () => throw UnimplementedError()),
              ),
              const SizedBox(height: 48, width: 120, child: Text('下一步')),
            ]),
          ),
        ));
        await tester.pump();
        final area = tester.getRect(find.byType(LxCenteredScroll));
        final content = tester.getRect(find
            .descendant(
                of: find.byType(LxCenteredScroll),
                matching: find.byType(Column))
            .at(1));
        // 样例讲解很短：垂直居中，上下空白相等（内容多时的 1/4 标准见 lx_centered_scroll_test）
        expect(
            area.bottom - content.bottom, closeTo(content.top - area.top, 2));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/lx_centered_${s}_$w.png'));
      });
    }
  }
}
