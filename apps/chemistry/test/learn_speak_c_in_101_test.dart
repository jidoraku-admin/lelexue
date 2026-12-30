import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/learn/learn_speaker.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/explain/explain.dart';
import 'package:shared/progress/progress_store.dart';

// C-IN-101：学页每屏有配图或演示、有朗读喇叭；「演示」一段是操作提示。
const _dir = 'assets/rj/g9a/learn';

class _Fake implements LearnSpeaker {
  final said = <String>[];
  @override
  bool get supported => true;
  @override
  void speak(String text) => said.add(text);
  @override
  void stop() {}
}

void main() {
  test('第一单元每屏有视觉，纯文字屏数为 0', () {
    final lib = parseLearnUnit(File('$_dir/unit01.json').readAsStringSync());
    var screens = 0;
    for (final l in lib.values) {
      for (final s in l.screens) {
        screens++;
        expect(LearnVisual.values, contains(learnVisualOf(s)));
      }
    }
    expect(screens, greaterThan(0));
  });

  test('u02–u07 每单元至少一屏接了看动画（animKey 有对应脚本）', () {
    for (var u = 2; u <= 7; u++) {
      final d = jsonDecode(File('$_dir/unit0$u.json').readAsStringSync());
      final keys = <String>[
        for (final l in d['lessons'] as List)
          for (final s in l['screens'] as List)
            if (s['animKey'] != null) s['animKey'] as String,
      ];
      expect(keys, isNotEmpty, reason: 'u0$u');
      for (final k in keys) {
        expect(
          File('assets/rj/g9a/data/animations/$k.json').existsSync(),
          isTrue,
        );
      }
    }
  });

  test('讲解脚本每课带演示数据（缺的列待补，不假装已有）', () {
    final d = jsonDecode(File('$_dir/explain_scripts.json').readAsStringSync());
    final missing = [
      for (final l in d['lessons'] as List)
        if (l['demoSpec'] == null) l['lessonId'],
    ];
    expect(missing, isEmpty);
  });

  for (final size in const [Size(390, 1400), Size(1280, 1400)]) {
    testWidgets('u01.l1 每屏有喇叭可点 ${size.width.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final lib = parseLearnUnit(File('$_dir/unit01.json').readAsStringSync());
      final lesson = lib['u01.l1']!;
      final fake = _Fake();
      final progress = LearnProgress(
        storage: InMemoryProgressStorage(),
        userId: UserId('u-c-in-101'),
      );
      final explain = ExplainLesson(
        lessonId: lesson.lessonId,
        title: '',
        script: const ExplainScript(what: '甲', why: '乙', demo: '丙一句描述'),
        demo: const ExplainDemoSpec(
          template: 'step_through',
          data: {
            'steps': [
              {'title': 'a', 'text': 'b'},
            ],
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: LearnPage(
            lesson: lesson,
            title: '课题 1',
            progress: progress,
            speaker: fake,
            explain: explain,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('learn-explain-toggle')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('丙一句描述'), findsNothing);
      expect(find.textContaining('点下面的演示'), findsWidgets);
      await tester.tap(find.byKey(const Key('learn-explain-speak')));
      expect(fake.said.single, contains('点下面的演示'));
      final hasLab = lesson.screens.any((x) => x.labId == 'u1_safety');
      expect(
        find.byKey(const Key('learn-explain-open-labdemo')),
        hasLab ? findsOneWidget : findsNothing,
      );
      final n = lesson.screens.length;
      for (var i = 0; i < n; i++) {
        final s = lesson.screens[i];
        if (i == 0) {
          // 第一屏带讲解卡，本屏文字在卡下方，滚一下再找喇叭。
          await tester.drag(find.byType(ListView).first, const Offset(0, -700));
          await tester.pump();
        }
        expect(
          find.byKey(const Key('learn-speak')),
          findsOneWidget,
          reason: '第 ${i + 1} 屏',
        );
        if (s.type == LearnScreenType.check) {
          await tester.tap(find.byKey(Key('learn-option-${s.check!.answer}')));
          await tester.pump();
        }
        if (i < n - 1) {
          await tester.tap(find.byKey(const Key('learn-next')));
          await tester.pump();
        }
      }
      await tester.tap(find.byKey(const Key('learn-speak')));
      expect(fake.said.length, 2);
    });
  }
}
