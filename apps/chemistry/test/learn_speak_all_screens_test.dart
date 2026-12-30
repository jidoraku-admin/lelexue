// 「学」页朗读喇叭：七个单元 28 课的每一屏都有喇叭，点一下就把本屏文字交给朗读，
// 内容不是空的、也不是别的屏的字。真实出声要在设备上听，这里只验到「交给朗读」这一步。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/learn/learn_data.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/learn/learn_speaker.dart';
import 'package:lelexue_chemistry/slices/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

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
  testWidgets('每课每一屏点喇叭都会朗读本屏文字', (t) async {
    t.view.physicalSize = const Size(1905, 840);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final lib = <String, LearnLesson>{};
    for (var u = 1; u <= 7; u++) {
      lib.addAll(
        parseLearnUnit(
          File('assets/rj/g9a/learn/unit0$u.json').readAsStringSync(),
        ),
      );
    }
    final bad = <String>[];
    var spoken = 0;
    for (final e in lib.entries) {
      final fake = _Fake();
      await t.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: LearnPage(
            lesson: e.value,
            title: e.key,
            speaker: fake,
            progress: LearnProgress(
              storage: InMemoryProgressStorage(),
              userId: UserId('u-${e.key}'),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < e.value.screens.length; i++) {
        final s = e.value.screens[i];
        final btn = find.byKey(const Key('learn-speak'));
        if (btn.evaluate().isEmpty) {
          bad.add('${e.key} 屏${i + 1}（${s.type.name}）没有喇叭');
        } else {
          final before = fake.said.length;
          await t.ensureVisible(btn.first);
          await t.tap(btn.first, warnIfMissed: false);
          await t.pump();
          if (fake.said.length != before + 1 || fake.said.last.trim().isEmpty) {
            bad.add('${e.key} 屏${i + 1}（${s.type.name}）点了没朗读');
          } else {
            spoken++;
            final want = s.type == LearnScreenType.check
                ? s.check!.stem
                : s.type == LearnScreenType.keypoints
                ? s.keyPoints.first
                : s.text;
            // 检查屏只念题干，不念选项（选项页面会打乱，念出来会和屏上顺序对不上，还可能泄露答案）。
            if (s.type == LearnScreenType.check &&
                fake.said.last.trim() != s.check!.stem.trim()) {
              bad.add('${e.key} 屏${i + 1} 检查屏朗读文字含选项：${fake.said.last}');
            }
            if (!fake.said.last.contains(want.substring(0, 4))) {
              bad.add('${e.key} 屏${i + 1} 朗读的不是本屏文字：${fake.said.last}');
            }
          }
        }
        // 检查屏要先答对才能往下。
        if (s.type == LearnScreenType.check) {
          final c = s.check!;
          await t.tap(find.byKey(Key('learn-option-${c.answer}')));
          await t.pump();
        }
        final next = find.byKey(const Key('learn-next'));
        if (next.evaluate().isNotEmpty) {
          await t.ensureVisible(next);
          await t.tap(next, warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 50));
        }
      }
    }
    // ignore: avoid_print
    print('朗读喇叭：${lib.length} 课，共点 $spoken 屏');
    expect(spoken, greaterThan(150));
    expect(bad, isEmpty, reason: bad.take(15).join('\n'));
  });
}
