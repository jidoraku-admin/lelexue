/// 「学」屏配图（EN-T-702）：每屏至少有一张画面，不新画，只用仓库里现成的插图。
///
/// 规则：先取本屏 words 里有插画的词；没有就在讲解文字里找有插画的英文词；
/// 仍然没有（如场景屏）就用本课所在单元的插图 assets/art/pep/units/unit（单元号）.svg。
library;

import 'learn_script.dart';
import 'word_art_index.dart';

/// 一屏最多并排几张词图。
const int learnPictureMax = 4;

/// 课号（如 `u3-a`、`u1-l2`）所属单元的插图；认不出单元用学科主插画。
String learnUnitArt(String lessonId) {
  final m = RegExp(r'^u(\d+)').firstMatch(lessonId);
  return m == null
      ? 'assets/art/pep/units/subject.svg'
      : 'assets/art/pep/units/unit${m.group(1)}.svg';
}

/// 本屏要显示的图（资源路径），至少一张。
List<String> learnPictureAssets(LearnScreen s, String lessonId) {
  final out = <String>[];
  void add(String w) {
    final a = wordArtAssetFor(w);
    if (a != null && !out.contains(a) && out.length < learnPictureMax) {
      out.add(a);
    }
  }

  s.words.forEach(add);
  if (out.isEmpty) {
    for (final m in RegExp('[A-Za-z]+').allMatches(s.text)) {
      add(m.group(0)!);
    }
  }
  return out.isEmpty ? [learnUnitArt(lessonId)] : out;
}
