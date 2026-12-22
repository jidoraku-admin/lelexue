import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/char_voice.dart';

void main() {
  test('读音文件名为码位十六进制', () {
    expect(CharVoice.fileName('绒'), '7ed2.mp3');
    expect(CharVoice.fileName('扬'), '626c.mp3');
  });

  test('读音已入库：ready 为 true，关闭播放时 play 静默返回', () async {
    expect(CharVoice.ready, isTrue);
    CharVoice.enabled = false;
    await CharVoice().play('绒');
    CharVoice.enabled = true;
  });

  test('每个生字卡的字都有读音文件，缺的已登记为待补', () {
    final missing = <String>[];
    void walk(Object? o) {
      if (o is Map) {
        final cc = o['charCards'];
        if (cc is Map) {
          for (final ch in cc.keys) {
            final name = CharVoice.fileName(ch as String);
            if (!File('assets/tongbian/g3a/voice/chars/$name').existsSync()) {
              missing.add(ch);
            }
          }
        }
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    for (var u = 1; u <= 8; u++) {
      walk(
        jsonDecode(
          File('assets/tongbian/g3a/chinese-learn-unit$u.json')
              .readAsStringSync(),
        ),
      );
    }
    // CH-93-b：缺文件的字必须都登记在 pendingVoice
    expect(missing.toSet().difference(CharVoice.pendingVoice), isEmpty);
    for (final c in '孵吗睛嚼舍贞笋侦睬威'.split('')) {
      expect(CharVoice.hasVoice(c), isTrue, reason: c);
      expect(
        File('assets/tongbian/g3a/voice/chars/${CharVoice.fileName(c)}')
            .existsSync(),
        isTrue,
        reason: c,
      );
    }
    expect(CharVoice.hasVoice('绒'), isTrue);
  });
}
