import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-380：题库 stem/options/answer 里的英文词必须落在教材词表、教材句型、
// 学页数据，或下面逐项核对过的白名单内（课本人物名、复数/变形、课本页面词）。
const _allowed = <String>{
  'sarah',
  'mike',
  'chen',
  'jie',
  'wu',
  'binbin',
  'sam',
  'thanks', // U6 p71 Happy birthday! — Thanks!（EN-T-459 resolution A2 第6条）
  'chant',
  'legs',
  'am',
  'eyes',
  'cats',
  'point',
  'trees',
  'hop',
  'start',
  'read',
  'look',
  'wave',
  'wings',
  'toes',
  'fresh',
  'pandas',
  'careful',
  'grapes',
  'swim',
  'again',
  'teacher',
  'sleep',
  'into',
  'spider',
  'child',
  'odd',
  'even',
  'bee',
  'not',
  'they',
  'love',
  'each',
  'other',
  'rabbits',
  'tigers',
  'lions',
  'shop',
  "let's",
  "you're",
  'bus',
  's',
  'pen',
  'book',
  'bag',
  'paper',
  'things',
  'needs',
  'sorry',
  'for',
  'oranges',
  'sing',
  'dogs',
  // 课本 p52、p64 的栏目名 Let's talk（EN-T-459 A2 第 1~3 条题干用）
  'talk',
  // 课本 p45–46 U4 Project：What do fruit trees need?（EN-T-458 resolution B2 第 2 条）
  'fruit',
};

Iterable<String> _words(String s) =>
    RegExp(r"[A-Za-z'’]+").allMatches(s).map((m) => m.group(0)!.toLowerCase().replaceAll('’', "'"));

Iterable<String> _strs(Object? o) sync* {
  if (o is String) {
    yield o;
  } else if (o is Map) {
    for (final e in o.entries) {
      if (e.key == 'kind') continue;
      yield* _strs(e.value);
    }
  } else if (o is List) {
    for (final v in o) {
      yield* _strs(v);
    }
  }
}

void main() {
  test('题库英文词均在教材词表/句型/学页或已核对白名单内', () {
    final known = <String>{..._allowed};
    final hw = jsonDecode(
      File('../../docs/data/english-pep-g3a-appendix-vocab.json')
          .readAsStringSync(),
    ) as Map;
    known.addAll((hw['headwords'] as List).cast<String>());
    known.addAll(
      _words(
        File('../../docs/data/english-pep-g3a-sentences.json')
            .readAsStringSync(),
      ),
    );
    for (final f in Directory('assets/data/pep').listSync().whereType<File>()) {
      if (RegExp(r'unit\d\.json$').hasMatch(f.path)) {
        known.addAll(_words(f.readAsStringSync()));
      }
    }
    final bad = <String>{};
    for (final f in Directory(
      'assets/data/pep/question_bank',
    ).listSync().whereType<File>()) {
      final qs = (jsonDecode(f.readAsStringSync()) as Map)['questions'] as List;
      for (final q in qs.cast<Map>()) {
        for (final k in ['stem', 'options', 'answer']) {
          for (final s in _strs(q[k])) {
            for (final w in _words(s)) {
              if (!known.contains(w)) bad.add('${q['id']}:$w');
            }
          }
        }
      }
    }
    expect(bad, isEmpty);
  });
}
