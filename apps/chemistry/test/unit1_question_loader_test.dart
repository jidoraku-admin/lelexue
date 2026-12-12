import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';

Map<String, dynamic> _q(String id, {int level = 1, int answer = 0}) => {
  'id': id,
  'knowledgePointId': 'k001',
  'level': level,
  'prompt': '题干',
  'options': ['甲', '乙'],
  'answerIndex': answer,
  'explanation': '解释',
};

Map<String, dynamic> _set(String name, List<Map<String, dynamic>> qs) => {
  'set': name,
  'questions': qs,
};

String _doc({Object? tip = '提示', Object? sets}) => jsonEncode({
  'safetyTip': tip,
  'sets':
      sets ??
      [
        _set('S', [_q('a')]),
      ],
});

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.text);
  final String text;
  @override
  Future<ByteData> load(String key) async {
    if (key != unit1QuestionsAssetPath) throw StateError('unexpected $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('真实数据文件', () {
    final data = parseUnit1Questions(
      File(unit1QuestionsAssetPath).readAsStringSync(),
    );

    test('六个题组齐全且非空', () {
      for (final s in [
        unit1SetU1aL1,
        unit1SetU1bL1,
        unit1SetU1aL2,
        unit1SetU1bL2,
        unit1SetU1aL3,
        unit1SetU1bL3,
      ]) {
        expect(data.of(s), isNotEmpty, reason: s);
      }
      expect(data.safetyTip, isNotEmpty);
    });

    test('题目 id 全局唯一，答案下标在范围内', () {
      final ids = <String>{};
      for (final qs in data.sets.values) {
        for (final q in qs) {
          expect(ids.add(q.id), isTrue, reason: q.id);
          expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
        }
      }
    });

    test('题组等级与后缀一致', () {
      expect(data.of(unit1SetU1aL1).every((q) => q.level == 1), isTrue);
      expect(data.of(unit1SetU1aL2).every((q) => q.level == 2), isTrue);
      expect(data.of(unit1SetU1bL3).every((q) => q.level == 3), isTrue);
    });
  });

  group('parseUnit1Questions 校验', () {
    test('合法数据可解析', () {
      expect(parseUnit1Questions(_doc()).of('S').single.id, 'a');
    });

    test('of 对未知题组抛 StateError', () {
      expect(() => parseUnit1Questions(_doc()).of('X'), throwsStateError);
    });

    final bad = <String, String>{
      '根节点非对象': '[]',
      '非法 JSON': '{',
      'safetyTip 缺失': _doc(tip: null),
      'safetyTip 为空': _doc(tip: ''),
      'sets 为空': _doc(sets: []),
      '题组重复': _doc(
        sets: [
          _set('S', [_q('a')]),
          _set('S', [_q('b')]),
        ],
      ),
      'questions 为空': _doc(sets: [_set('S', [])]),
      'id 重复': _doc(
        sets: [
          _set('S', [_q('a'), _q('a')]),
        ],
      ),
      '等级越界': _doc(
        sets: [
          _set('S', [_q('a', level: 4)]),
        ],
      ),
      '答案下标越界': _doc(
        sets: [
          _set('S', [_q('a', answer: 2)]),
        ],
      ),
      '字段类型错误': _doc(
        sets: [
          _set('S', [
            {..._q('a'), 'prompt': 1},
          ]),
        ],
      ),
    };
    bad.forEach((name, raw) {
      test('拒绝：$name', () {
        expect(() => parseUnit1Questions(raw), throwsFormatException);
      });
    });
  });

  test('loadUnit1Questions 从 AssetBundle 读取并解析', () async {
    final s = await loadUnit1Questions(_FakeBundle(_doc()));
    expect(s.of('S'), hasLength(1));
  });
}
