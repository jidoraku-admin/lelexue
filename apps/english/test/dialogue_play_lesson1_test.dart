import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';

/// EN-T-479：对话摆演第 1 课够一局（至少 3 个场景、6 步），台词都有语音，只用本课学的问候、道别、问名字。
void main() {
  test('Unit 1 第 1 课：对话摆演至少 3 个场景、台词都有语音', () {
    final json = jsonDecode(
      File('assets/data/pep/dialogue_play.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final audio = jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final keys = (audio['entries'] as Map? ?? audio).keys.toSet();
    final scenes = dialogueScenesFromJson(json, 'unit1', lesson: 1, count: 99);
    expect(scenes.length, greaterThanOrEqualTo(3));
    final steps = scenes.fold<int>(0, (n, s) => n + s.steps.length);
    expect(steps, greaterThanOrEqualTo(6));
    const allowed = {
      'Hello!',
      'Hi!',
      'Bye!',
      "What's your name?",
      "Hi, I'm Sarah.",
      'Bye, Mike!',
    };
    for (final s in scenes) {
      for (final st in s.steps) {
        expect(
          keys,
          contains(st.audioId),
          reason: '${s.title}：${st.line} 没有语音',
        );
        expect(
          allowed,
          contains(st.line),
          reason: '${s.title}：${st.line} 不是第 1 课的内容',
        );
      }
    }
  });
}
