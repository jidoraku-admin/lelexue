import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final scripts = parseLearnScripts(
    File('assets/learn/pep/unit1.json').readAsStringSync(),
  );

  setUp(() => SpeechPlayer.enabled = false);

  test('解析：Unit 1 三课，要点与小检查都在', () {
    expect(learnScriptAsset('Unit 1'), 'assets/learn/pep/unit1.json');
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
      t.widget<LxButton>(find.byKey(const Key('learn-prev'))).onPressed,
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
      t.widget<LxButton>(find.byKey(const Key('learn-next'))).onPressed,
      isNull,
    );
    final c = scripts[1]!.screens.last.check!;
    await t.tap(find.byKey(Key('learn-option-${c.answer}')));
    await t.pump();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pump();
    expect(find.byKey(const Key('learn-points')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('learn-complete')));
    await t.tap(find.byKey(const Key('learn-complete')));
    await t.pumpAndSettle();
    expect(done, 1);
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
      t.widget<LxButton>(find.byKey(const Key('learn-next'))).onPressed,
      isNotNull,
    );
  });

  testWidgets('学页顶部有进度条与分段条（EN-T-326）', (t) async {
    await pump(t);
    expect(find.byKey(const Key('lesson-phase-0')), findsOneWidget);
    expect(find.byType(LessonProgressBar), findsOneWidget);
  });
}
