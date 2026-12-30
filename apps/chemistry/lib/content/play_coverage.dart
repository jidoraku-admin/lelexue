// C-IN-281：某知识点某星级的操作玩法「累计计分次数」。
// 只有累计 ≥ [kPlayCoverMin] 次，才可以把同点同星级的三选一入口隐藏；
// 不足 5 次的，三选一入口要恢复，学生才有足够多的作答次数（掌握标准 M2/M3）。
import 'fragment_words_model.dart';
import 'pour_sort_model.dart';
import 'triple_match_model.dart';

const int kPlayCoverMin = 5;

/// [knowledgePointId] 在 [level] 星由三类玩法给出的计分作答数：
/// 倒水分类每个物品、碎片拼词每个目标词、三合一每组各算一次。
int playScoredCount(
  String knowledgePointId,
  int level, {
  required List<PourLevel> pours,
  required List<FragmentLevel> fragments,
  required List<TripleLevel> triples,
}) {
  var n = 0;
  for (final p in pours) {
    if (p.knowledgePointId == knowledgePointId && p.level == level) {
      n += p.items.length;
    }
  }
  for (final f in fragments) {
    if (f.knowledgePointId == knowledgePointId && f.level == level) {
      n += f.targets.length;
    }
  }
  for (final t in triples) {
    if (t.knowledgePointId == knowledgePointId && t.level == level) {
      n += t.groups.length;
    }
  }
  return n;
}

/// 该点该星级的玩法作答数是否够 [kPlayCoverMin]，够了才算「被玩法覆盖」。
bool playCovers(
  String knowledgePointId,
  int level, {
  required List<PourLevel> pours,
  required List<FragmentLevel> fragments,
  required List<TripleLevel> triples,
}) =>
    playScoredCount(
      knowledgePointId,
      level,
      pours: pours,
      fragments: fragments,
      triples: triples,
    ) >=
    kPlayCoverMin;
