import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  final src = File('assets/pep/g8a/data/ch02-workshop-soundproof.json')
      .readAsStringSync();
  final data = parseSoundproofData(src);
  const good = {
    'wall': 'brick',
    'door': 'solid-door',
    'window': 'double-glass',
    'floor': 'carpet',
    'inner': 'foam',
  };

  test('数据：5 槽、2 个干扰部件不属于任何槽，每槽有高档部件', () {
    expect(data.slots.length, 5);
    final kinds = {for (final s in data.slots) ...s.acceptsKind};
    final extra = data.parts.where((p) => !kinds.contains(p.part.kind));
    expect(extra.length, 2);
    for (final s in data.slots) {
      expect(
        data.parts.any(
          (p) => s.acceptsKind.contains(p.part.kind) && p.tier == 2,
        ),
        isTrue,
      );
    }
  });

  test('逐部位说明：文案取自数据，未放置用数据文案', () {
    final lines = data.explain({'wall': 'brick'});
    expect(lines.length, data.slots.length);
    expect(lines.first, contains(data.text('tier2')));
    expect(lines.last, contains(data.text('unplaced')));
  });

  test('判定：5 槽均高档才全对；干扰部件放不上去', () {
    expect(data.judge(good).correct, isTrue);
    final bad = {...good, 'door': 'gap-door'};
    final r = data.judge(bad);
    expect(r.correct, isFalse);
    expect(r.perSlot!['door'], isFalse);
    expect(r.perSlot!['wall'], isTrue);
    expect(data.judge({...good}..remove('inner')).correct, isFalse);
    final e = DragBuildEngine()..start(data.buildConfig(onAnswer: (_) {}));
    expect(e.place('wall', 'speaker'), isFalse);
  });

  test('噪声档位与最薄弱处由档位推出', () {
    expect(data.noiseLevel(good), 0);
    expect(data.weakest(good), 'none');
    final mid = {...good, 'door': 'thin-door'};
    expect(data.noiseLevel(mid), 1);
    expect(data.weakest(mid), 'door');
    final loud = {
      ...good,
      'door': 'gap-door',
      'floor': 'tile',
      'inner': 'smooth',
    };
    expect(data.noiseLevel(loud), 2);
  });

  test('星级：第 1–2 次且预测对 3★；第 3–4 次或预测错 2★；其余 1★', () {
    expect(SoundproofData.stars(attempt: 2, predictionOk: true), 3);
    expect(SoundproofData.stars(attempt: 2, predictionOk: false), 2);
    expect(SoundproofData.stars(attempt: 4, predictionOk: true), 2);
    expect(SoundproofData.stars(attempt: 5, predictionOk: true), 1);
  });

  testWidgets('页面：整关流程可走完', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch02WorkshopSoundproofPage(source: src)),
    );
    expect(find.byKey(const Key('w2-start')), findsOneWidget);
    await tester.tap(find.byKey(const Key('w2-start')));
    await tester.pump();
    expect(find.byKey(const Key('w2-build')), findsOneWidget);
  });

  testWidgets('结算：有重试按钮；预测无标准答案时不计入答对数（PH-IN-159）', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var replayed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Ch02WorkshopDoneView(
              data: data,
              predictionOk: false,
              predictionGraded: false,
              attempt: 5,
              onReplay: () => replayed++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('一次答对 0 / 2 题'), findsNothing);
    expect(find.text('一次答对 0 / 1 题'), findsOneWidget);
    final replay = find.byKey(const Key('physics-replay'));
    expect(replay, findsWidgets);
    await tester.tap(replay.first);
    expect(replayed, 1);
  });
}
