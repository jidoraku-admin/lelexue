import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-13-h：V1–V15 在各学科条目形态上的回归（question-model §6）。
/// 每个学科用自己的编码前缀、学段与题型登记构造一道合法已发布题，
/// 再逐条破坏，断言触发对应规则。
class Subj {
  const Subj(this.name, this.stage, this.grade, this.type, this.kind);
  final String name, stage, type, kind;
  final int grade;
}

const subjects = [
  Subj('math', 'primary', 3, 'math.observe_choice', 'choice'),
  Subj('chinese', 'primary', 3, 'chinese.fill_word', 'choice'),
  Subj('english', 'primary', 3, 'english.choose', 'choice'),
  Subj('physics', 'junior', 8, 'physics.concept_choice', 'choice'),
  Subj('chemistry', 'junior', 9, 'chemistry.concept_choice', 'choice'),
];

Map<String, dynamic> good(Subj s) => {
      'id': '${s.name}.g${s.grade}a.u01.i001',
      'subject': s.name,
      'stage': s.stage,
      'grade': s.grade,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['${s.name}.g${s.grade}a.u01.k001'],
      'itemType': s.type,
      'difficulty': 2,
      'stem': {'text': '题干'},
      'options': [
        {'text': 'A'},
        {'text': 'B'},
      ],
      'answer': {'kind': s.kind, 'index': 1},
      'explanation': {'text': '解析'},
      'source': {'origin': 'original'},
      'review': {
        'reviewer': 'r1',
        'result': 'pass',
        'reviewedAt': '2026-12-05T00:00:00Z'
      },
      'version': 1,
      'status': 'published',
    };

Set<String> rulesOf(Map<String, dynamic> q, Subj s, {Set<String>? assets}) =>
    validateQuestion(q, registry: {s.type: s.kind}, assetIds: assets)
        .map((e) => e.rule)
        .toSet();

void main() {
  for (final s in subjects) {
    group(s.name, () {
      test('合法已发布题无错误', () {
        expect(rulesOf(good(s), s), isEmpty);
      });

      test('V1 缺必填', () {
        expect(rulesOf(good(s)..remove('stem'), s), contains('V1'));
        expect(rulesOf(good(s)..remove('explanation'), s), contains('V1'));
        expect(rulesOf(good(s)..remove('review'), s), contains('V1'));
      });

      test('V2 枚举', () {
        expect(rulesOf(good(s)..['subject'] = 'art', s), contains('V2'));
        expect(rulesOf(good(s)..['status'] = 'x', s), contains('V2'));
      });

      test('V3 数值范围', () {
        expect(rulesOf(good(s)..['grade'] = 13, s), contains('V3'));
        expect(rulesOf(good(s)..['volume'] = 3, s), contains('V3'));
        expect(rulesOf(good(s)..['difficulty'] = 6, s), contains('V3'));
      });

      test('V4 学段与年级', () {
        final bad = good(s)
          ..['stage'] = s.stage == 'primary' ? 'senior' : 'primary';
        expect(rulesOf(bad, s), contains('V4'));
      });

      test('V5 知识点前缀', () {
        final other = s.name == 'math' ? 'chinese' : 'math';
        final q = good(s)..['knowledgePoints'] = ['$other.g3a.u01.k001'];
        expect(rulesOf(q, s), contains('V5'));
        expect(rulesOf(good(s)..['knowledgePoints'] = [], s), contains('V5'));
      });

      test('V6 V9 题型登记', () {
        expect(
            validateQuestion(good(s), registry: {'other.type': 'choice'})
                .map((e) => e.rule),
            contains('V6'));
        expect(
            validateQuestion(good(s), registry: {s.type: 'text'})
                .map((e) => e.rule),
            contains('V9'));
      });

      test('V7 V8 题干与选项索引', () {
        expect(rulesOf(good(s)..['stem'] = {'text': ''}, s), contains('V7'));
        final q = good(s)..['answer'] = {'kind': s.kind, 'index': 5};
        expect(rulesOf(q, s), contains('V8'));
      });

      test('V10 text 答案', () {
        final q = good(s)
          ..remove('options')
          ..['answer'] = {'kind': 'text', 'accepted': <String>[]};
        final r = validateQuestion(q, registry: {s.type: 'text'})
            .map((e) => e.rule);
        expect(r, contains('V10'));
      });

      test('V11 资源清单', () {
        final q = good(s)..['stem'] = {'image': 'missing.png'};
        expect(rulesOf(q, s, assets: {'other.png'}), contains('V11'));
        expect(rulesOf(q, s, assets: {'missing.png'}), isNot(contains('V11')));
      });

      test('V12 唯一性', () {
        expect(validateUniqueness([good(s), good(s)]).map((e) => e.rule),
            ['V12']);
        expect(validateUniqueness([good(s), good(s)..['version'] = 2]),
            isEmpty);
      });

      test('V13 状态机', () {
        final draft = good(s)..['status'] = 'draft';
        expect(validateTransition(draft, good(s)).map((e) => e.rule),
            contains('V13'));
        final ok = good(s)..['status'] = 'pending_review';
        expect(validateTransition(draft, ok), isEmpty);
      });

      test('V14 发布审核', () {
        final q = good(s)..['review'] = {'reviewer': '', 'result': 'fail'};
        expect(rulesOf(q, s), contains('V14'));
      });

      test('V15 已发布修改递增版本', () {
        final noBump = good(s)..['status'] = 'pending_review';
        expect(validateTransition(good(s), noBump).map((e) => e.rule),
            contains('V15'));
        final bump = good(s)
          ..['status'] = 'pending_review'
          ..['version'] = 2;
        expect(validateTransition(good(s), bump), isEmpty);
      });
    });
  }
}
