import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-380：cards 与各游戏数据里的英文内容（词、句、标签）必须落在教材词表、
// 教材句型、学页数据或已核对题库内。note/id/路径/中文说明不计。
const _skipKeys = <String>{
  'note',
  'id',
  'zh',
  'kind',
  'edition',
  'volume',
  'unit',
  'authored_by',
  'validation',
  'title',
  'thumb',
  'img',
  'imageAsset',
  'audioAsset',
  'slowAudioAsset',
  'image',
  'icon',
  'emoji',
  'src',
  'anim',
  'speaker',
  'group',
};

// 逐项核对：已知词的复数/变形、U4 水果词（lesson-kp-map u04.a.fruit-words）、
// 拼写对比里的美式写法 color。
const _allowed = <String>{
  // EN-T-459：pen（p42 U4 Letters）、book（p34–35 U3 Project 图画书）教材里有，
  // 原先靠 U4 ch018 旧选项被动带入，ch018 改写后在此显式登记。
  'pen',
  'book',
  'ears',
  'hands',
  'arms',
  'elephants',
  'let',
  'fruit',
  'color',
};

Iterable<String> _words(String s) =>
    RegExp(r"[A-Za-z']+").allMatches(s).map((m) => m.group(0)!.toLowerCase());

Iterable<String> _strs(Object? o) sync* {
  if (o is String) {
    if (!o.startsWith('assets/')) yield o;
  } else if (o is Map) {
    for (final e in o.entries) {
      if (_skipKeys.contains(e.key)) continue;
      yield* _strs(e.value);
    }
  } else if (o is List) {
    for (final v in o) {
      yield* _strs(v);
    }
  }
}

void main() {
  test('cards 与游戏数据英文词均在教材范围内（EN-T-380）', () {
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
    final dir = Directory('assets/data/pep');
    for (final f in dir.listSync().whereType<File>()) {
      if (RegExp(r'unit\d\.json$').hasMatch(f.path)) {
        known.addAll(_words(f.readAsStringSync()));
      }
    }
    for (final f in Directory(
      'assets/data/pep/question_bank',
    ).listSync().whereType<File>()) {
      for (final s in _strs(jsonDecode(f.readAsStringSync()))) {
        known.addAll(_words(s));
      }
    }
    final files = <File>[
      ...Directory('assets/data/pep/cards').listSync().whereType<File>(),
      for (final n in [
        'ruin_puzzle',
        'exam_hall',
        'listen_place',
        'dialogue_play',
        'shop_stall',
        'match_clear',
        'guess_sort',
        'sentence_tap',
      ])
        File('assets/data/pep/$n.json'),
    ];
    final bad = <String>{};
    for (final f in files) {
      for (final s in _strs(jsonDecode(f.readAsStringSync()))) {
        for (final w in _words(s)) {
          // 自然拼读卡里的字母/字母组合（at、ph、ou…）不是词。
          if (w.length > 2 && !known.contains(w)) bad.add('${f.path.split('/').last}:$w');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
