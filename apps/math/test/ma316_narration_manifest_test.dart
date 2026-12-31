import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:shared/narration/packaged_clips.dart';

/// 配音清单与学页旁白对得上：清单里每个指纹都能在某一屏的朗读原文里找到、文件存在；
/// 40 课逐屏：每屏朗读原文（页面点喇叭时读的那段）的指纹必须在清单里。
void main() {
  const dir = 'assets/narration/math';
  final manifest = (jsonDecode(
    File('$dir/manifest.json').readAsStringSync(),
  ) as Map).cast<String, String>();

  // 逐课逐屏朗读原文的指纹 → 位置
  final byFp = <String, String>{};
  final screenFp = <String, String>{};
  for (var u = 1; u <= 7; u++) {
    final raw = File('assets/pep/g3a/learn/unit0$u.json').readAsStringSync();
    parseLearnUnit(raw).forEach((id, lesson) {
      for (var i = 0; i < lesson.screens.length; i++) {
        final fp = narrationFingerprint(mathLearnSpeechText(lesson.screens[i]));
        byFp[fp] = '$id#$i';
        screenFp['$id#$i'] = fp;
      }
    });
  }

  test('清单里每个指纹：文件存在，并对应学页某一屏的朗读原文', () {
    expect(manifest, isNotEmpty);
    manifest.forEach((fp, file) {
      expect(File('$dir/$file').existsSync(), isTrue, reason: file);
      expect(byFp.containsKey(fp), isTrue, reason: '$fp 在学页里找不到对应屏');
    });
  });

  test('40 课逐屏：每屏朗读原文的指纹都在清单里（点喇叭放的是录音，不退回设备朗读）', () {
    expect(screenFp.length, greaterThan(200));
    final lessons = {for (final k in screenFp.keys) k.split('#').first};
    expect(lessons, hasLength(40));
    final missing = [
      for (final e in screenFp.entries)
        if (!manifest.containsKey(e.value) &&
            !_pendingRecording.contains(e.value))
          e.key,
    ];
    expect(missing, isEmpty, reason: '这些屏的朗读原文没有对应录音：$missing');
  });

  test('待录名单里的屏确实还没有录音；录好并入清单后要从名单里删掉', () {
    for (final fp in _pendingRecording) {
      expect(manifest.containsKey(fp), isFalse, reason: '$fp 已有录音，请从待录名单删除');
      expect(byFp.containsKey(fp), isTrue, reason: '$fp 在学页里找不到对应屏');
    }
  });
}

/// 补录清单-3（漏讲中优先 12 屏）、补录清单-4（补图新增 6 屏）：旁白已交录音，录好并入清单前先放行。
const _pendingRecording = <String>{
  'c5046838ece32921',
  '37c1eed66ec1b337',
  'ce88a91a31fe36e8',
  '15c215017d9163b0',
  '4e7ae34e60312e84',
  'fd6a34dfceaf182b',
  '6711e9481eabbd38',
  '9d89eb7c35985454',
  '80e561cb3db56a8b',
  '80b2268f9affafe4',
  '09b6966f9943125a',
  'caca3b4bbd32e26b',
  // 补录清单-4（补图时新增 6 屏）
  'd9f00dc16ff946d7', '0d19d28c5955f9b0', '0d0a7061c9c13493',
  '42d0fd2995c09714', '804063448c8381ed', 'ec46404d0df05073',
};
