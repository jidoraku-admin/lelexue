/// 「学」屏配图（EN-T-702）：每屏至少有一张画面，不新画，只用仓库里现成的插图。
///
/// 规则：先取本屏 words 里有插画的词；没有就在讲解文字里找有插画的英文词；
/// 仍然没有（如场景屏）就用本课所在单元的插图 assets/art/pep/units/unit（单元号）.svg。
library;

import '../data/english_edition.dart';
import 'learn_script.dart';
import 'word_art_index.dart';

/// 一屏最多并排几张词图。
const int learnPictureMax = 8;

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
    if (isNoPictureWord(w)) return;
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

/// 有课图的 18 课（六个单元 × a/b/c）。课图 960×400，课卡头图和「学」第 1 屏都用它。
const Set<String> lessonSceneIds = {
  'u1-a',
  'u1-b',
  'u1-c',
  'u2-a',
  'u2-b',
  'u2-c',
  'u3-a',
  'u3-b',
  'u3-c',
  'u4-a',
  'u4-b',
  'u4-c',
  'u5-a',
  'u5-b',
  'u5-c',
  'u6-a',
  'u6-b',
  'u6-c',
};

/// 单元号（`unit1`）加课号（1、2、3）得到课图编号，如 `u1-a`；没有课图返回 null。
String? lessonSceneId(String unitCode, int lessonNumber) {
  final m = RegExp(
    r'^unit\s*(\d+)$',
    caseSensitive: false,
  ).firstMatch(unitCode.trim());
  if (m == null || lessonNumber < 1 || lessonNumber > 26) return null;
  final id = 'u${m.group(1)}-${String.fromCharCode(0x60 + lessonNumber)}';
  return lessonSceneIds.contains(id) ? id : null;
}

/// 课图资源路径。[learn] 为 true 时优先取「学」第 1 屏专用图（目前只有 u1-a 有）。
String? lessonSceneAsset(String lessonId, {bool learn = false}) {
  if (!lessonSceneIds.contains(lessonId)) return null;
  final base = englishEditionBase('assets/art');
  if (learn && lessonId == 'u1-a') return '$base/scenes/u1-a-learn.jpg';
  return '$base/scenes/$lessonId.jpg';
}
