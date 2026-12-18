import 'package:lelexue_english/data/english_edition.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  englishEditionDir = ''; // 本测试覆盖旧版（精通版）单元结构，EN-T-273 清理时一并改为 PEP 数据
  final scripts = parseLearnScripts(
    File('assets/learn/unit1.json').readAsStringSync(),
  );

  setUp(() => SpeechPlayer.enabled = false);

  test('解析：Unit 1 三课，要点与小检查都在', () {
    expect(learnScriptAsset('Unit 1'), 'assets/learn/unit1.json');
    expect(learnScriptAsset('abc'), isNull);
    expect(scripts.keys, [1, 2, 3]);
    for (final s in scripts.values) {
      expect(s.keyPoints, isNotEmpty);
      expect(s.screens.last.type, LearnScreenType.check);
      expect(s.screens.last.check, isNotNull);
    }
  });

  Future<void> pump(WidgetTester t, {VoidCallback? onDone}) async {
    await t.pumpWidget(
      MaterialApp(
        home: LearnFlowPage(
          script: scripts[1]!,
          onComplete: () async => onDone?.call(),
        ),
      ),
    );
  }

  Future<void> toCheck(WidgetTester t) async {
    while (find.byKey(const Key('learn-option-0')).evaluate().isEmpty) {
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pump();
    }
  }

  testWidgets('逐屏播放：下一屏、上一屏；小检查答对后进本课要点并完成', (t) async {
    var done = 0;
    await pump(t, onDone: () => done++);
    expect(find.byKey(const Key('learn-screen-0')), findsOneWidget);
    expect(
      t.widget<OutlinedButton>(find.byKey(const Key('learn-prev'))).onPressed,
      isNull,
    );
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pump();
    expect(find.byKey(const Key('learn-screen-1')), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-prev')));
    await t.pump();
    expect(find.byKey(const Key('learn-screen-0')), findsOneWidget);
    await toCheck(t);
    // 小检查未答前不能进下一屏
    expect(
      t.widget<FilledButton>(find.byKey(const Key('learn-next'))).onPressed,
      isNull,
    );
    final c = scripts[1]!.screens.last.check!;
    await t.tap(find.byKey(Key('learn-option-${c.answer}')));
    await t.pump();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pump();
    expect(find.byKey(const Key('learn-points')), findsOneWidget);
    await t.tap(find.byKey(const Key('learn-complete')));
    await t.pumpAndSettle();
    expect(done, 1);
  });

  testWidgets('生词屏显示拼读拆分，每个有拆分的词一块（EN-T-255 ①）', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pump();
    final words = scripts[1]!.screens[1].words;
    expect(words, isNotEmpty);
    expect(find.byKey(const Key('phonics-split')), findsNWidgets(words.length));
    expect(find.text('/h/'), findsWidgets);
  });

  testWidgets('小检查答错先回放对应屏，第二次答错也放行', (t) async {
    await pump(t);
    await toCheck(t);
    final c = scripts[1]!.screens.last.check!;
    final wrong = c.answer == 0 ? 1 : 0;
    await t.tap(find.byKey(Key('learn-option-$wrong')));
    await t.pump();
    expect(find.byKey(Key('learn-screen-${c.replayScreen}')), findsOneWidget);
    await toCheck(t);
    await t.tap(find.byKey(Key('learn-option-$wrong')));
    await t.pump();
    expect(
      t.widget<FilledButton>(find.byKey(const Key('learn-next'))).onPressed,
      isNotNull,
    );
  });
}
