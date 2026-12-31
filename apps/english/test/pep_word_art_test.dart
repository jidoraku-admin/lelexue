import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-269：PEP 三上词图（原创 2D 卡通矢量 SVG）。
/// 词来自 docs/source-texts 中已入库的 PEP 页（身体部位、宠物、野生动物）。
/// 其余单元的词待 EN-T-261 词表定稿后补图并扩充本清单。
const _words = [
  'arm', 'ear', 'eye', 'hand', 'mouth', //
  'dog', 'cat', 'bird', 'rabbit', 'fish', //
  'fox', 'panda', 'elephant', 'monkey', 'tiger', 'lion', //
  'father', 'mother', 'brother', 'sister', 'grandfather', 'grandmother', //
  'uncle', 'aunt', 'cousin', //
  'smile', 'listen', 'say', 'share', 'help', //
  'leg', 'pig', 'baby', 'tree', 'egg', 'hat', 'kite', //
  // pencil、eraser 已按 EN-T-329 删除
  'pen', 'ruler', 'bus', //
  'apple', 'banana', 'orange', 'grape', //
  'water', 'cake', //
  'flower', 'grass', 'red', 'yellow', 'blue', 'green', //
  'one', 'two', 'three', 'four', 'five', //
  'boy', 'girl', 'big', 'small', 'tall', 'long', //
  //
  'purple', 'white', 'black', 'pink', 'brown', //
  'head', 'duck', 'bear', //
  'six', 'seven', 'eight', 'nine', 'ten', //
  'book', 'bag', //
  'sun', //
  'pet', 'animal', 'nest', 'sing', 'play', 'dig', //
  'fruit', //
  'friend', 'dad', //
  'sit_down', 'mum', 'miss', 'mr', 'make', //
  'cute', //
  'hello', 'good_morning', 'happy_birthday', //
  'thank_you', 'look', 'yes', 'no', //
  'good', 'bad', 'new', 'nice', 'like', 'name', //
  //
  'hi', 'bye', 'he', 'they', 'you', 'use', 'my', 'have', //
  'i', 'your', 'his', 'this', 'can', 'need', 'some', 'too', 'what', //
  'am', 'is', 'it', 'a', 'and', 'ok', 'or', 'are', 'but', //
  'grandma', 'grandpa', 'me', 'that', 'family', //
  'for', 'has', //
  'farm', 'air', 'plant', 'give', //
  'go', 'zoo', 'giraffe', 'fast', //
  'school', 'garden', 'us', 'them', 'sea', 'draw', //
  'old', 'year', 'oclock', 'cut', 'eat', 'colour',
  'run', 'swim', 'sleep', 'turn_around', 'jump', 'touch',
];

/// 2026-12-31 换成成套的新小图（512×512 jpg，缩到 256 后嵌进 SVG，路径与索引不变）；
/// 这些词的图允许含位图，体积放宽到 16KB，其余词仍是纯矢量。
const _rasterWords = {
  'grandmother', 'grandma', 'grandfather', 'grandpa', 'mother', 'mum', //
  'dad', 'father', 'uncle', 'brother', 'boy', 'sing', 'happy_birthday', //
  'cut', 'eat', 'run', 'swim', 'sleep', 'turn_around', //
  'sister', 'aunt', 'cousin', 'jump', 'touch',
};

void main() {
  final dir = Directory('assets/art/pep/words');

  test('每个词都有一张 SVG，且是合法、非空、不含课本文字的矢量图', () {
    for (final w in _words) {
      final f = File('${dir.path}/$w.svg');
      expect(f.existsSync(), isTrue, reason: '缺图：$w');
      final s = f.readAsStringSync();
      expect(s.startsWith('<svg'), isTrue, reason: w);
      expect(s.trimRight().endsWith('</svg>'), isTrue, reason: w);
      expect(s.contains('viewBox="0 0 256 256"'), isTrue, reason: w);
      expect(s.contains('<text'), isFalse, reason: '$w 不得含文字');
      final raster = _rasterWords.contains(w);
      expect(s.contains('<image'), raster, reason: '$w 嵌位图与否与清单不符');
      expect(
        f.lengthSync() < (raster ? 16 : 8) * 1024,
        isTrue,
        reason: '$w 过大',
      );
    }
  });

  test('目录中没有清单之外的图，也没有重复', () {
    final names = dir
        .listSync()
        .map((e) => e.uri.pathSegments.last.replaceAll('.svg', ''))
        .toSet();
    expect(names, _words.toSet());
    expect(_words.toSet().length, _words.length);
  });

  test('六个单元数据里出现的每个词都有图', () {
    for (var u = 1; u <= 6; u++) {
      final raw = File('assets/data/pep/unit$u.json').readAsStringSync();
      final words = <String>{};
      void walk(dynamic x) {
        if (x is Map) {
          final en = x['en'];
          if (en is String && RegExp(r'^[A-Za-z ]+$').hasMatch(en)) {
            words.add(en.toLowerCase().replaceAll(' ', '_'));
          }
          x.values.forEach(walk);
        } else if (x is List) {
          x.forEach(walk);
        }
      }

      walk(jsonDecode(raw));
      for (final w in words) {
        expect(
          File('${dir.path}/$w.svg').existsSync(),
          isTrue,
          reason: 'Unit $u 缺词图：$w',
        );
      }
    }
  });

  test('pubspec 已登记词图目录', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('assets/art/pep/words/'),
    );
  });
}
