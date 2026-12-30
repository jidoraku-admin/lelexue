import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_speaker.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

class _FakeSpeaker implements LearnSpeaker {
  final List<String> spoken = [];
  @override
  bool get supported => true;
  @override
  void speak(String text) => spoken.add(text);
  @override
  void stop() {}
}

// 复查发现部分第 3 屏点「朗读这一屏」没有声音：显示朗读按钮的屏，必须有可读文字，
// 点了必须交出这段文字（设备朗读才有东西读）。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  for (final ch in ['ch01', 'ch02', 'ch03', 'ch04', 'ch05', 'ch06']) {
    final lessons = parseLearnChapter(
      File('assets/pep/g8a/learn/$ch.json').readAsStringSync(),
    );

    test('$ch 每屏都有可朗读的文字', () {
      for (final l in lessons) {
        for (var i = 0; i < l.screens.length; i++) {
          final t = learnSpokenText(l.screens[i]).trim();
          expect(
            t.length,
            greaterThanOrEqualTo(6),
            reason: '${l.lessonId}#${i + 1}',
          );
        }
      }
    });

    testWidgets('$ch 每屏点喇叭都交出本屏文字', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final lesson in lessons) {
        final fake = _FakeSpeaker();
        await t.pumpWidget(
          MaterialApp(
            home: LearnLessonPage(
              key: ValueKey(lesson.lessonId),
              title: 't',
              lesson: lesson,
              texts: texts,
              speaker: fake,
              simBuilder: (_) => const SizedBox(),
            ),
          ),
        );
        await t.pumpAndSettle();
        for (var i = 0; i < lesson.screens.length; i++) {
          final tag = '${lesson.lessonId}#${i + 1}';
          final before = fake.spoken.length;
          await t.ensureVisible(find.byKey(const Key('learn-speaker')));
          await t.tap(find.byKey(const Key('learn-speaker')));
          await t.pump();
          expect(fake.spoken.length, before + 1, reason: tag);
          expect(
            fake.spoken.last,
            learnSpokenText(lesson.screens[i]),
            reason: tag,
          );
          final c = lesson.screens[i].check;
          if (c != null) {
            await t.tap(find.byKey(Key('learn-option-${c.answer}')));
            await t.pump();
          }
          final next = find.byKey(const Key('learn-next'));
          if (next.evaluate().isEmpty) break;
          await t.tap(next);
          await t.pumpAndSettle();
        }
      }
    });
  }
}
