import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/shishi_guide.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

// MA-05-d：视视向导区经 S-12 接入，状态随答题联动（MA-05-c 状态表）。
const _item = Unit01Item(
  id: 'math.g3.v1.u01.k001',
  game: 'x',
  prompt: '题',
  answer: '对',
  distractors: ['错'],
  hint: '换个角度',
);

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('答错灯调暗，2.5s 后回落 idle', (t) async {
    await t.pumpWidget(
      _app(Unit01Page(items: const [_item], showConcepts: false)),
    );
    expect(find.byKey(const Key('shishi-lamp-idle')), findsOneWidget);
    await t.tap(find.byKey(const Key('option-错')));
    await t.pump();
    expect(find.byKey(const Key('shishi-lamp-wrong')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2600));
    expect(find.byKey(const Key('shishi-lamp-idle')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('答对灯亮起，2s 后回落', (t) async {
    await t.pumpWidget(
      _app(Unit01Page(items: const [_item], showConcepts: false)),
    );
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    expect(find.byKey(const Key('shishi-lamp-cheer')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2100));
    expect(find.byKey(const Key('shishi-lamp-idle')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('状态机经 S-12 切换，减少动态效果时可正常渲染', (t) async {
    final svc = buildMathAnimationService();
    await t.pumpWidget(
      _app(
        ShishiGuide(service: svc, state: ShishiState.hint, caption: '换个角度'),
        reduce: true,
      ),
    );
    expect(find.byKey(const Key('shishi-lamp-hint')), findsOneWidget);
    expect(find.text('换个角度'), findsOneWidget);
    expect(shishiLampColor(ShishiState.hint), LxColors.sun);
    await t.pump(const Duration(seconds: 4));
    await t.pumpWidget(const SizedBox());
  });
}
