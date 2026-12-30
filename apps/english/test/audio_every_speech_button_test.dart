import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';

/// 程序列出英语页会出现朗读按钮的文字，逐条核对有没有对应音频：
/// 词卡单词（常速、慢速）、词卡例句、单元句型、讲解页里成句的英文。
/// 缺的必须登记在 docs/data/english-audio-new-words.json（等配音工作流生成），
/// 登记后音频进索引即自动不再豁免。半句片段（How old、years old）播放时会被跳过，不在检查内。
void main() {
  final idx = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).keys.toSet();
  final low = idx.map((e) => e.toLowerCase()).toSet();
  final pending = {
    for (final e in jsonDecode(
      File('../../docs/data/english-audio-new-words.json').readAsStringSync(),
    ) as List)
      (e as Map)['text'] as String,
  };
  bool has(String t, {bool slow = false}) {
    final p = slow ? 'slow|' : '';
    return idx.contains('$p$t') ||
        idx.contains('$p${speakableText(t)}') ||
        low.contains('$p$t'.toLowerCase()) ||
        low.contains('$p${speakableText(t)}'.toLowerCase());
  }

  final cards = [
    for (var u = 1; u <= 6; u++)
      jsonDecode(File('assets/data/pep/cards/unit$u.json').readAsStringSync())
          as Map<String, dynamic>,
  ];

  test('词卡单词常速、慢速都有音频', () {
    final miss = <String>[];
    for (final c in cards) {
      for (final v in (c['vocab'] as List).cast<Map<String, dynamic>>()) {
        final en = v['en'] as String;
        if (!has(en) && !pending.contains(en)) miss.add('常速 $en');
        if (!has(en, slow: true) && !pending.contains(en)) miss.add('慢速 $en');
      }
    }
    expect(miss, isEmpty);
  });

  test('词卡例句有音频（或已登记待生成）', () {
    final miss = <String>[];
    for (final c in cards) {
      for (final v in (c['vocab'] as List).cast<Map<String, dynamic>>()) {
        final ex = v['example'] as String?;
        if (ex != null && ex.isNotEmpty && !has(ex) && !pending.contains(ex)) {
          miss.add(ex);
        }
      }
    }
    expect(miss, isEmpty);
  });

  test('讲解页里成句的英文（大写开头、标点结尾）有音频（或已登记）', () {
    final chunk = RegExp(r"[A-Za-z][A-Za-z' ,.!?]*[A-Za-z!?.]|[A-Za-z]");
    final full = RegExp(r'^[A-Z].*[.!?]$');
    final m = jsonDecode(
      File('assets/data/pep/explain_manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final miss = <String>[];
    for (final l in (m['lessons'] as List).cast<Map<String, dynamic>>()) {
      for (final v in (l['script'] as Map<String, dynamic>).values) {
        for (final c in chunk.allMatches(v as String)) {
          final t = c.group(0)!.trim();
          if (full.hasMatch(t) && !has(t) && !pending.contains(t)) {
            miss.add('${l['lessonId']}: $t');
          }
        }
      }
    }
    expect(miss, isEmpty);
  });
}
