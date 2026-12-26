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

  test('EN-T-457：第二批确认错（E2/S3、E5、E6、E16、E17、T5、T6）', () {
    String all(String f) => jsonEncode(_load(f));
    final cd1 = all('${b}unit1_complete_dialogue.json');
    expect(cd1, isNot(contains('needs help')));
    expect(all('${b}unit1_judge_passage.json'), isNot(contains('I need help')));
    expect(
      all('assets/data/pep/cards/unit1.json'),
      isNot(contains('I need help')),
    );
    expect(all('${b}unit2_choose.json'), contains('同学旁边站着一个男孩'));
    expect(
      all('${b}unit2_complete_dialogue.json'),
      contains("B: No, it's my ____."),
    );
    final ruin = all('assets/data/pep/ruin_puzzle.json');
    expect(ruin, contains('我也很高兴认识你'));
    expect(ruin, isNot(contains('她是我的表姐')));
    final u3 = all('${b}unit3_choose.json');
    expect(u3, isNot(contains("It's the elephant.")));
    for (final f in [
      'unit3_choose',
      'unit3_judge_passage',
      'unit3_transform',
    ]) {
      expect(all('$b$f.json'), isNot(contains('单脚跳')));
    }
    expect(all('${b}unit3_judge_passage.json'), isNot(contains('Teacher:')));
    expect(all('assets/learn/pep/unit3.json'), isNot(contains('单脚跳')));
    final letters = _load('assets/learn/pep/letters.json');
    expect(jsonEncode(letters['pages'][0]), contains('"Bob"'));
  });

  test('EN-T-457 第三批：E12/E14/E15/E20/S2/S5', () {
    String all(String p) => File(p).readAsStringSync();
    final rp = all('assets/data/pep/ruin_puzzle.json');
    expect(rp, contains('Is that your brother?'));
    expect(rp, isNot(contains('I have a big family.')));
    final c1 = all('${b}unit1_choose.json');
    expect(c1, contains('按课本 Listen and do，做 Wave your arm.'));
    expect(c1, isNot(contains('bus 公共汽车')));
    expect(c1, isNot(contains('red 红色')));
    expect(
      all('${b}unit1_complete_dialogue.json'),
      isNot(contains('Here is a cake')),
    );
    expect(all('${b}unit2_listen_choose.json'), isNot(contains('婴儿妹妹')));
    expect(all('assets/data/pep/dialogue_play.json'), contains('堂（表）亲笑着挥了挥手'));
  });

  test('EN-T-459 S4：教材没有 Sorry，U1 题库与附录 1 不再出现', () {
    String all(String p) => File(p).readAsStringSync();
    expect(all('${b}unit1_complete_dialogue.json'), isNot(contains('Sorry')));
    expect(all('assets/learn/pep/appendix.json'), isNot(contains('Sorry')));
  });
}
