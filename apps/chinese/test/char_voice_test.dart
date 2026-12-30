import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/char_voice.dart';

void main() {
  test('读音文件名为带调音节', () {
    expect(CharVoice.fileName('róng'), 'rong2.mp3');
    expect(CharVoice.fileName('lǜ'), 'lv4.mp3');
    expect(CharVoice.fileName('xué'), 'xue2.mp3');
    expect(CharVoice.fileName('shi'), 'shi0.mp3');
    expect(CharVoice.fileName('jìn'), 'jin4.mp3');
    expect(CharVoice.fileName('jīn'), 'jin1.mp3');
  });

  test('读音已入库：ready 为 true，关闭播放时 play 静默返回', () async {
    expect(CharVoice.ready, isTrue);
    CharVoice.enabled = false;
    await CharVoice().play('绒', pinyin: 'róng');
    CharVoice.enabled = true;
  });

  test('每个字卡的读法都有音节录音，对不上的已登记停用', () {
    final missing = <String>{};
    void walk(Object? o) {
      if (o is Map) {
        final cc = o['charCards'];
        if (cc is Map) {
          for (final c in cc.values) {
            final py = (c as Map)['pinyin'] as String;
            final name = CharVoice.fileName(py);
            final exists = File('assets/tongbian/g3a/voice/syllables/$name')
                .existsSync();
            if (!exists) missing.add(name.replaceAll('.mp3', ''));
            if (exists) {
              expect(
                CharVoice.unverifiedSyllables,
                isNot(contains(name.replaceAll('.mp3', ''))),
              );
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
    expect(missing.difference(CharVoice.unverifiedSyllables), isEmpty);
  });

  test('停用的音节 hasReading 为 false，其余为 true', () {
    addTearDown(CharVoice.unverifiedSyllables.clear);
    expect(CharVoice.hasReading('tiān'), isTrue);
    expect(CharVoice.hasReading('wāng'), isTrue);
    CharVoice.unverifiedSyllables.addAll({'wang1', 'bei0'});
    expect(CharVoice.hasReading('wāng'), isFalse);
    expect(CharVoice.hasReading('bei'), isFalse);
    expect(CharVoice.hasReading('tiān'), isTrue);
  });

  test('原 11 个停用音节都已有录音文件并启用（未经真人听过）', () {
    expect(CharVoice.unverifiedSyllables, isEmpty);
    for (final s in [
      'ao4', 'bei0', 'bi4', 'er3', 'ju4', 'liao4', 'ou3', 'pin2', 'pu2', //
      'wa1', 'wang1',
    ]) {
      expect(
        File('assets/tongbian/g3a/voice/syllables/$s.mp3').existsSync(),
        isTrue,
        reason: s,
      );
    }
  });
}
