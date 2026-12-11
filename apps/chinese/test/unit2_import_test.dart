import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';

/// CH-22（语文-52）：第 2 单元只导数据、不改代码（0025 第 2 条）。
/// 拼音为人工逐字核对结果（人教版三年级上册第 4–7 课生字，带调拼音）。
const _verified = <String, String>{
  '庭': 'tíng',
  '斜': 'xié',
  '萧': 'xiāo',
  '粘': 'zhān',
  '印': 'yìn',
  '凌': 'líng',
  '钥': 'yào',
  '缤': 'bīn',
  '邮': 'yóu',
  '抖': 'dǒu',
  '振': 'zhèn',
  '辽': 'liáo',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final raw = File('assets/data/chinese-unit2.json').readAsStringSync();
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final chars = jsonDecode(
    File('../../docs/data/chinese-g3a-unit-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{};
  for (final u in (chars['units'] as List).cast<Map>()) {
    if (u['unit'] != 2) continue;
    for (final l in (u['lessons'] as List).cast<Map>()) {
      lessonChars[l['lesson'] as int] = <String>{
        ...(l['headerChars'] as List).cast<String>(),
        ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
      };
    }
  }

  test('与 docs/data 同源（逐字节一致）', () {
    expect(raw, File('../../docs/data/chinese-unit2.json').readAsStringSync());
  });

  test('经 loadUnitData(2) 加载，单元编号为 2，各玩法数据齐全', () async {
    final d = await loadUnitData(2);
    expect(d.unit, 2);
    expect(d.matchPairs.length, greaterThanOrEqualTo(6));
    expect(d.sentenceFills, isNotEmpty);
    expect(d.transferFills, isNotEmpty);
    expect(d.reading.questions, isNotEmpty);
    expect(d.fallingTargets, isNotEmpty);
  });

  test('配对字拼音与核对表一致，且属于所标课次（第 4–7 课）', () {
    final pairs = ((json['stepA_match'] as Map)['pairs'] as List).cast<Map>();
    for (final p in pairs) {
      expect(p['pinyin'], _verified[p['char']], reason: '${p['char']} 拼音不符');
      expect(
        lessonChars[p['lesson']]!.contains(p['char']),
        isTrue,
        reason: '${p['char']} 不属于第 ${p['lesson']} 课',
      );
    }
  });

  test('选词题的答案在选项内，选项不重复；填空题答案含本课生字', () {
    for (final key in ['stepSentenceFill', 'stepTransfer']) {
      final qs = ((json[key] as Map)['questions'] as List).cast<Map>();
      for (final q in qs) {
        final opts = (q['options'] as List).cast<String>();
        expect(opts.toSet().length, opts.length, reason: '${q['id']} 选项重复');
        final ans = opts[q['answerIndex'] as int];
        if (key == 'stepSentenceFill') {
          final pool = lessonChars[q['lesson']]!;
          expect(
            ans.split('').any(pool.contains),
            isTrue,
            reason: '${q['id']} 答案「$ans」不含第 ${q['lesson']} 课生字',
          );
        }
      }
    }
  });
}
