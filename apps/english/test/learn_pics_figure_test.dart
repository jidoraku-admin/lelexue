import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/learn_figures.dart';

/// 句子配图（EN-T-894）：三屏有图，图文件都在；其余屏不受影响。
void main() {
  test('u3-a 第 5 屏、u4-b 第 4 屏、u5-c 第 8 屏有句子配图，图文件存在', () {
    for (final k in const [('u3-a', 5), ('u4-b', 4), ('u5-c', 8)]) {
      final f = learnFigureFor(k.$1, k.$2);
      expect(f, isA<PicsFigure>(), reason: '${k.$1}#${k.$2}');
      for (final (name, caption) in (f! as PicsFigure).items) {
        expect(
          File('assets/art/pep/pics/$name.jpg').existsSync(),
          isTrue,
          reason: name,
        );
        expect(caption, isNotEmpty);
      }
    }
    expect(learnFigureFor('u3-a', 4), isNull);
  });
}
