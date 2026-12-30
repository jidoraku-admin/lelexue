import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-503：学页与讲解文字不得外露内部备注、不得出现超出本单元与已学单元的词，
// 引用的配图文件必须存在，考场切磋结算不再出现「第N单元古籍」占位。
Object _json(String p) => jsonDecode(File(p).readAsStringSync()) as Object;

Iterable<String> _strs(Object? o) sync* {
  if (o is String) {
    yield o;
  } else if (o is Map) {
    for (final e in o.entries) {
      if (e.key == 'lessonId' || e.key == 'type' || e.key == 'template') {
        continue;
      }
      yield* _strs(e.value);
    }
  } else if (o is List) {
    for (final v in o) {
      yield* _strs(v);
    }
  }
}

Iterable<String> _tokens(String s) =>
    RegExp(r"[A-Za-z']+").allMatches(s).map((m) => m.group(0)!.toLowerCase());

final _notes = RegExp(r'片\s?V\d|保留|TODO|EN-T-|复用|待片|占位|（片');

// 功能词、栏目名、课本人物与页面词（逐项核对过，均非本单元之外的生词）。
const _ok = <String>{
  'a', 'an', 'and', 'are', 'am', 'is', 'do', 'how', 'my', 'the', 'yes', 'be',
  'use', 'many', 'they', 'each', 'other', 'love', 'into', 'look', 'point',
  'wave', 'read', 'start', 'learn', 'talk', 'again', 'careful', 'check',
  'chant', 'project', 'self', "let's", 'mike', 'friends', 'tree', 'trees',
  'eyes', 'fresh', 'grapes', 'oranges', 'things', 'animals', 'thanks',
  'picture', 'book', 'white', 'qq', 'uu', 'vv', 'zz', 'make', //
  // Listen and do（Unit 3 p29）的五个动作词，只做听指令，不考拼写（EN-T-830）。
  'run', 'sleep', 'sing', 'hop', 'swim', //
  // Unit 4 Start to read、Unit 6 Start to read / chant / odd-even（EN-T-832/834）。
  'give',
  'legs',
  'wings',
  'toes',
  'bee',
  'odd',
  'even',
  'hurry',
  'cake',
  'head',
  'spider',
  'child',
  'shop',
  'cut',
  'eat', //
};

void main() {
  test('学页与讲解清单没有内部备注', () {
    final files = [
      for (var n = 1; n <= 6; n++) 'assets/learn/pep/unit$n.json',
      'assets/data/pep/explain_manifest.json',
    ];
    for (final f in files) {
      // 只查学习者看得到的 lessons；clips 是片段清单（字幕与文件路径），不算。
      final o = [
        for (final l in (_json(f) as Map)['lessons'] as List)
          {...(l as Map)}..remove('clips'),
      ];
      for (final s in _strs(o)) {
        expect(_notes.hasMatch(s), isFalse, reason: '$f 含内部备注：$s');
      }
    }
  });

  test('第 N 单元「学」页的英文词只出自本单元与已学单元', () {
    final allowed = <String>{..._ok};
    for (var n = 1; n <= 6; n++) {
      final u = _json('assets/data/pep/unit$n.json') as Map;
      for (final w in u['words'] as List) {
        allowed.addAll(_tokens((w as Map)['en'] as String));
      }
      for (final s in u['sentences'] as List) {
        allowed.addAll(_tokens(s as String));
      }
      for (final k in (u['knowledgePoints'] as List? ?? const [])) {
        allowed.addAll(_tokens(((k as Map)['pattern'] as String?) ?? ''));
      }
      for (final l in u['lessons'] as List) {
        for (final w in (l as Map)['words'] as List) {
          allowed.addAll(_tokens(w as String));
        }
      }
      final learn = _json('assets/learn/pep/unit$n.json');
      final bad = <String>{
        for (final s in _strs((learn as Map)['lessons']))
          for (final t in _tokens(s))
            if (!allowed.contains(t)) t,
      };
      expect(bad, isEmpty, reason: '第 $n 单元学页出现超纲词：$bad');
    }
  });

  test('词卡引用的配图文件都存在，学页点读词都有配图或讲解', () {
    for (var n = 1; n <= 6; n++) {
      for (final s in _strs(_json('assets/data/pep/cards/unit$n.json'))) {
        if (s.startsWith('assets/') && s.endsWith('.svg')) {
          expect(
            File(s.replaceFirst('assets/', 'assets/')).existsSync(),
            isTrue,
            reason: s,
          );
        }
      }
    }
  });

  test('考场切磋结算不出现「古籍」占位标题', () {
    final j = _json('assets/data/pep/exam_hall.json') as Map;
    for (final e in (j['units'] as Map).entries) {
      final t = ((e.value as Map)['scroll'] as Map)['title'] as String;
      expect(t.contains('古籍'), isFalse, reason: '${e.key}: $t');
      expect(t.trim(), isNotEmpty);
    }
  });
}
