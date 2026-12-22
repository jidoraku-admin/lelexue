// PH-IN-23：知识点表与 Boss 考点来自数据；换一份数据（第二册假数据）不改 .dart 即可工作。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_logic.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_session.dart';

import 'support/knowledge_fixture.dart';

String _bankText(String kp) => '''
{"bank":"fake","texts":{${ch02BossTextKeys.map((k) => '"$k":"文案"').join(',')}},"items":[
 {"id":"f1","subject":"physics","stage":"junior","grade":9,"volume":9,"unit":"u01",
  "knowledgePoints":["$kp"],"itemType":"physics.choice","level":1,"difficulty":2,
  "stem":{"text":"题干"},"options":[{"text":"甲"},{"text":"乙"}],
  "answer":{"kind":"choice","index":0},"explanation":{"text":"解释"},
  "source":{"origin":"original","reference":"假数据","generator":"manual"},
  "version":1,"status":"draft"}]}''';

void main() {
  test('知识点表：六章 35 个知识点，其中 31 个是 Boss 考点，id 不重复', () {
    expect(knowledgeTable.points.length, 35);
    expect(knowledgeTable.points.where((p) => p.bossPoint != null).length, 31);
    expect(knowledgeTable.points.map((p) => p.id).toSet().length, 35);
    expect(kpNames('ch02').length, 7);
    expect(kpNames('ch99'), isEmpty);
  });

  test('每个 Boss 题库的知识点都登记在表里且是 Boss 考点', () {
    for (var ch = 1; ch <= 6; ch++) {
      final bank = const QuestionBankLoader()
          .parse(File('assets/pep/g8a/data/ch0$ch-boss.json').readAsStringSync());
      for (final it in bank.items) {
        expect(knowledgeTable.bossPointOf(it.knowledgePoint), isNotNull,
            reason: it.id);
      }
    }
  });

  test('第二册假数据：换知识点表即换考点与名称，不改代码', () {
    final fake = KnowledgePointTable.parse('''
{"schema":1,"knowledgePoints":[
 {"id":"physics.g9.v9.u01.k001","unit":"ch02","name":"假知识点甲","bossPoint":"s3"},
 {"id":"physics.g9.v9.u01.k002","unit":"ch02","name":"假知识点乙","bossPoint":"s1"}]}''');
    expect(fake.namesOf('ch02'), {
      'physics.g9.v9.u01.k001': '假知识点甲',
      'physics.g9.v9.u01.k002': '假知识点乙',
    });
    final bank = const QuestionBankLoader()
        .parse(_bankText('physics.g9.v9.u01.k001'));
    final qs = Ch02BossQuestions.fromBank(bank, fake);
    expect(qs.formal.single.point, Ch02BossPoint.s3);
    final sel = ReviewSelector(bank, names: fake.namesOf('ch02'));
    expect(sel.names['physics.g9.v9.u01.k001'], '假知识点甲');
  });

  test('知识点不在表中：抛出格式错误', () {
    final bank = const QuestionBankLoader()
        .parse(_bankText('physics.g8.v1.u99.k001'));
    expect(() => Ch02BossQuestions.fromBank(bank, knowledgeTable),
        throwsA(isA<LevelFormatException>()));
  });
}
