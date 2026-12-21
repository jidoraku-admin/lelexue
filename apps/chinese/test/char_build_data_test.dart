import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/char_build_data.dart';
import 'package:shared/question/question_validator.dart';

import 'volume_paths.dart';

const _registry = <String, String>{'chinese.char_build': 'pairs'};

Map<String, dynamic> _load(String f) =>
    jsonDecode(File('$testVolumeDir/$f').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  for (final u in [1, 2]) {
    group('第 $u 单元', () {
      final json = _load('chinese-unit$u-charbuild-items.json');
      final src = _load('chinese-unit$u.json');
      final cards = <String, ({String radical, int lesson})>{};
      final b = src['stepB_cardplay'] as Map;
      for (final c in [b['start'], ...(b['hand'] as List)]) {
        c as Map;
        cards[c['char'] as String] = (
          radical: c['radical'] as String,
          lesson: c['lesson'] as int,
        );
      }

      test('每题通过契约 v1 校验，draft，id 唯一', () {
        for (final q in (json['items'] as List).cast<Map<String, dynamic>>()) {
          expect(validateQuestion(q, registry: _registry), isEmpty,
              reason: q['id'] as String);
          expect(q['status'], 'draft');
        }
      });

      test('解析成功；部件含源数据的偏旁，课次一致，答案与部件一致', () {
        final items = parseCharBuildItems(json);
        expect(items.length, greaterThanOrEqualTo(5));
        for (final i in items) {
          final card = cards[i.char];
          expect(card, isNotNull, reason: i.char);
          expect(i.parts.map((p) => p.text), contains(card!.radical),
              reason: i.char);
          expect(i.lesson, card.lesson, reason: i.char);
          expect(i.reason, isNotEmpty);
          for (final d in i.distractors) {
            expect(i.parts.map((p) => p.text), isNot(contains(d)));
          }
        }
        final raw = (json['items'] as List).cast<Map>();
        for (var k = 0; k < raw.length; k++) {
          final pairs = ((raw[k]['answer'] as Map)['pairs'] as List)
              .map((p) => '${p[0]}:${p[1]}')
              .toSet();
          expect(pairs, items[k].solution.entries.map((e) => '${e.key}:${e.value}').toSet());
        }
      });
    });
  }

  group('缺字段抛 FormatException', () {
    Map<String, dynamic> one(void Function(Map<String, dynamic> p) mut) {
      final p = <String, dynamic>{
        'char': '招',
        'layout': 'left-right',
        'parts': [
          {'text': '扌', 'slot': 'l'},
          {'text': '召', 'slot': 'r'},
        ],
        'reason': '手',
      };
      mut(p);
      return {
        'items': [
          {'id': 'a', 'params': p},
        ],
      };
    }

    test('合规可解析', () => expect(parseCharBuildItems(one((_) {})), hasLength(1)));
    test('缺 char', () => expect(() => parseCharBuildItems(one((p) => p.remove('char'))), throwsFormatException));
    test('缺 reason', () => expect(() => parseCharBuildItems(one((p) => p.remove('reason'))), throwsFormatException));
    test('布局不认识', () => expect(() => parseCharBuildItems(one((p) => p['layout'] = 'x')), throwsFormatException));
    test('槽位与布局不符', () => expect(() => parseCharBuildItems(one((p) => p['layout'] = 'top-bottom')), throwsFormatException));
    test('没有 items', () => expect(() => parseCharBuildItems({}), throwsFormatException));
  });
}
