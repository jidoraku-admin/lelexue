import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/judge_transform.dart';

dynamic _load(String p) => jsonDecode(File(p).readAsStringSync());

void main() {
  const b = 'assets/data/pep/question_bank/';
  test('EN-T-457：U1 ch013 题干为 chant 自问自答', () {
    final q = (_load('${b}unit1_choose.json')['questions'] as List).firstWhere(
      (e) => e['id'] == 'english.g3.pep.u01.ch013',
    );
    expect(q['stem']['text'], contains('自己问自己'));
  });
  test('EN-T-457：U2 jp003/jp005 说话人一致', () {
    final l = _load('${b}unit2_judge_passage.json')['questions'] as List;
    final j3 = l.firstWhere((e) => e['id'] == 'english.g3.pep.u02.jp003');
    final j5 = l.firstWhere((e) => e['id'] == 'english.g3.pep.u02.jp005');
    expect(j3['stem']['text'], contains("Sarah: No, it's my mum."));
    expect(j3['stem']['text'], isNot(contains('Chen Jie')));
    expect(j5['stem']['text'], isNot(contains('Chen Jie')));
  });
  test('EN-T-457：U3 ruin_puzzle u3-p2 无自相矛盾的 fish 句', () {
    final s = jsonEncode(_load('assets/data/pep/ruin_puzzle.json'));
    final i = s.indexOf('"u3-p2"');
    final seg = s.substring(i, s.indexOf('}', i));
    expect(seg, isNot(contains('I have a fish')));
    expect(seg, contains('I like rabbits.'));
  });
  test('EN-T-457：transform 判题兼容弯引号、逗号、It is 展开', () {
    expect(
      judgeTransformText(
        accepted: ["It's OK.", 'It is OK'],
        input: 'It’s OK',
        level: 2,
      ).verdict,
      JudgeVerdict.correct,
    );
    expect(
      judgeTransformText(
        accepted: ['Nice to meet you too.'],
        input: 'Nice to meet you, too.',
        level: 2,
      ).verdict,
      JudgeVerdict.correct,
    );
    final u1 = jsonEncode(_load('${b}unit1_transform.json'));
    expect(u1, contains('Nice to meet you, too.'));
    expect(u1, contains('I am Wu Binbin'));
  });
}
