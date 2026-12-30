import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-726：逐个发音按钮核对——词卡拖拼拼完读的例句、点词成句的句子、课本活动的听力提示，
/// 在 audio_index.json 里都有音频（词汇卡的点读还要有慢速档），文件存在（缺了点了没声音，SpeechPlayer 静默跳过）。
void main() {
  final index = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).cast<String, String>();

  void collect(Object? o, String key, Set<String> out) {
    if (o is Map) {
      o.forEach((k, v) {
        if (k == key && v is String && v.isNotEmpty) out.add(v);
        collect(v, key, out);
      });
    } else if (o is List) {
      for (final x in o) {
        collect(x, key, out);
      }
    }
  }

  Set<String> texts(String glob, String key) {
    final out = <String>{};
    final files = glob.endsWith('/')
        ? Directory(glob)
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.json'))
              .toList()
        : [File(glob)];
    for (final f in files) {
      collect(jsonDecode(f.readAsStringSync()), key, out);
    }
    return out;
  }

  bool english(String t) => RegExp(r'^[\x20-\x7e’]+$').hasMatch(t);

  void expectSpoken(String what, Set<String> all, {bool slow = false}) {
    final missing = <String>[];
    for (final t in all.where(english)) {
      for (final k in [t, if (slow) 'slow|$t']) {
        final f = index[k];
        if (f == null || !File('assets/audio/$f').existsSync()) missing.add(k);
      }
    }
    expect(missing, isEmpty, reason: '$what 缺音频：$missing');
  }

  test('词卡拖拼拼完读的例句（cards/unit*.json 的 example）有音频', () {
    final ex = <String>{};
    for (final f in Directory(
      'assets/data/pep/cards',
    ).listSync().whereType<File>()) {
      collect(jsonDecode(f.readAsStringSync()), 'example', ex);
    }
    expect(ex, isNotEmpty);
    expectSpoken('词卡拖拼例句', ex);
  });

  test('「学」页词汇卡的点读：词有正常与慢速音频', () {
    final w = <String>{};
    for (final f in Directory(
      'assets/data/pep/cards',
    ).listSync().whereType<File>()) {
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final v in (d['vocab'] as List)) {
        w.add((v as Map)['en'] as String);
      }
    }
    expect(w, isNotEmpty);
    expectSpoken('词汇卡', w, slow: true);
  });

  test('点词成句的句子有音频', () {
    final d = jsonDecode(
      File('assets/data/pep/sentence_tap.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final en = <String>{};
    collect(d['units'], 'en', en);
    expect(en, isNotEmpty);
    expectSpoken('点词成句', en);
  });

  test('课本活动的听力提示有音频', () {
    final p = texts('assets/data/pep/textbook_activities.json', 'prompt');
    expect(p, isNotEmpty);
    expectSpoken('课本活动', p);
  });
}
