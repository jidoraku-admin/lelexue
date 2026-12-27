import 'dart:math';

/// 寻宝配对用的一个词：英文、中文意思。
class MatchWord {
  const MatchWord(this.en, this.zh);
  final String en;
  final String zh;
}

/// 一站的玩法：听音找图 / 看词找图。
enum TreasureMode { hear, read }

/// 一站：一屏 [tiles] 张图，按 [targets] 的顺序一个一个找。
class TreasurePhase {
  const TreasurePhase({
    required this.mode,
    required this.tiles,
    required this.targets,
  });
  final TreasureMode mode;
  final List<MatchWord> tiles;
  final List<MatchWord> targets;
}

enum TreasurePick { right, wrong, ignored }

/// 从 treasure_match.json 的 `units[<unitKey>].words` 读词表，再和单元词表对上中文意思；
/// 单元里没有的词跳过；缺单元返回空。
List<MatchWord> treasureWordsFromJson(
  Map<String, dynamic> json,
  Map<String, String> zhByEn,
  String unitKey,
) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  final out = <MatchWord>[];
  final seen = <String>{};
  for (final w in (u?['words'] as List? ?? const [])) {
    final en = '$w';
    final zh = zhByEn[en];
    if (zh == null || !seen.add(en)) continue;
    out.add(MatchWord(en, zh));
  }
  return out;
}

/// 寻宝配对（EN-T-642 重做，纯 Dart）：宝藏地图分两站，每站一屏 [tileCount] 张图。
/// 第一站「听音找宝」：听一个词，点出对应的图；第二站「看词找宝」：看英文词，点出对应的图。
/// 点对：这张图挖出宝石；点错：这张图盖上、排除，不扣分；同一个词错满 [hintAfter] 次，亮出正确那张。
/// 每个词只当一次目标。全部找到即结束。
class TreasureMatchRound {
  TreasureMatchRound({
    required List<MatchWord> pool,
    int seed = 0,
    this.tileCount = 9,
    this.hearCount = 5,
    this.readCount = 4,
    this.hintAfter = 2,
  }) {
    final need = hearCount + readCount;
    if (pool.length < max(need, tileCount)) {
      throw ArgumentError('词不够：至少 ${max(need, tileCount)} 个');
    }
    final rnd = Random(seed);
    final order = [...pool]..shuffle(rnd);
    final targetsA = order.take(hearCount).toList();
    final targetsB = order.skip(hearCount).take(readCount).toList();
    List<MatchWord> tilesFor(List<MatchWord> targets) {
      final fill = [
        for (final w in pool)
          if (!targets.contains(w)) w,
      ]..shuffle(rnd);
      return [...targets, ...fill.take(tileCount - targets.length)]
        ..shuffle(rnd);
    }

    phases = [
      TreasurePhase(
        mode: TreasureMode.hear,
        tiles: tilesFor(targetsA),
        targets: targetsA,
      ),
      TreasurePhase(
        mode: TreasureMode.read,
        tiles: tilesFor(targetsB),
        targets: targetsB,
      ),
    ];
  }

  final int tileCount;
  final int hearCount;
  final int readCount;
  final int hintAfter;
  late final List<TreasurePhase> phases;

  int phaseIndex = 0;
  int targetIndex = 0;
  int _misses = 0;
  int _firstTry = 0;
  final Set<String> _covered = {};
  final Set<String> _found = {};
  final List<MatchWord> _learned = [];

  bool get finished => phaseIndex >= phases.length;
  TreasurePhase get phase => phases[phaseIndex];
  MatchWord get target => phase.targets[targetIndex];
  int get total => hearCount + readCount;
  int get foundCount => _learned.length;
  int get firstTryCorrect => _firstTry;
  List<MatchWord> get learned => List.unmodifiable(_learned);
  bool isFound(String en) => _found.contains(en);
  bool isCovered(String en) => _covered.contains(en);

  /// 这个词已错满 [hintAfter] 次，亮出正确那张。
  bool get hinting => !finished && _misses >= hintAfter;

  /// 当前目标已错几次。
  int get misses => _misses;

  /// 点第 [en] 张图。
  TreasurePick pick(String en) {
    if (finished || _found.contains(en) || _covered.contains(en)) {
      return TreasurePick.ignored;
    }
    if (en == target.en) {
      if (_misses == 0) _firstTry++;
      _found.add(en);
      _learned.add(target);
      _misses = 0;
      _covered.clear();
      targetIndex++;
      if (targetIndex >= phase.targets.length) {
        phaseIndex++;
        targetIndex = 0;
        _found.clear();
      }
      return TreasurePick.right;
    }
    _misses++;
    _covered.add(en);
    return TreasurePick.wrong;
  }
}
