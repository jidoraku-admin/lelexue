// CH-137：文字找茬的作答逻辑（与界面分离）。
// 点一个字：不是错字 → notError；是错字 → 进入改正；改正时选对 → fixed，选错 → wrongFix。
// 不限时；找全并改正全部错字才算一篇完成。通过 onAnswer 上报（0010：框架不计分）。
import 'package:shared/game_kit/game_kit.dart';

import '../data/spot_items.dart';
import 'option_shuffle.dart';

enum SpotTap { notError, alreadyFixed, pick }

enum SpotFix { fixed, wrongFix }

class SpotSession {
  SpotSession(this.passage, this.onAnswer, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _since = _clock();
  }

  final SpotPassage passage;
  final AnswerReporter onAnswer;
  final DateTime Function() _clock;
  late DateTime _since;
  final Set<int> _fixed = {};
  int? _picking;

  late final List<int> _chars = passage.text.runes.toList();

  int get length => _chars.length;

  String charAt(int i) {
    final e = _errorAt(i);
    return e != null && _fixed.contains(i)
        ? e.right
        : String.fromCharCode(_chars[i]);
  }

  int get fixedCount => _fixed.length;
  int get total => passage.errors.length;
  bool get isComplete => _fixed.length == total;
  int? get picking => _picking;
  bool isFixed(int i) => _fixed.contains(i);
  SpotError? get pickingError => _picking == null ? null : _errorAt(_picking!);

  SpotError? _errorAt(int i) {
    for (final e in passage.errors) {
      if (e.at == i) return e;
    }
    return null;
  }

  void _report(String id, bool correct) {
    final now = _clock();
    onAnswer(
      GameAnswer(
        itemId: id,
        correct: correct,
        durationMs: now.difference(_since).inMilliseconds,
      ),
    );
    _since = now;
  }

  SpotTap tap(int i) {
    if (i < 0 || i >= _chars.length) throw RangeError.index(i, _chars);
    final e = _errorAt(i);
    if (e == null) {
      _report('${passage.id}-miss$i', false);
      return SpotTap.notError;
    }
    if (_fixed.contains(i)) return SpotTap.alreadyFixed;
    _picking = i;
    return SpotTap.pick;
  }

  /// CH-166：改错选项按「篇号-错字位置」固定洗牌，正确字不再总在第一位；按内容判分，不依赖位置。
  List<String> shuffledOptions(SpotError e) {
    final i = e.options.indexOf(e.right);
    return shuffleOptions('${passage.id}-${e.at}', e.options, i).options;
  }

  void cancelPick() => _picking = null;

  SpotFix choose(String option) {
    final e = pickingError;
    if (e == null) throw StateError('没有正在改正的字');
    final ok = option == e.right;
    _report('${passage.id}-${e.at}', ok);
    if (!ok) return SpotFix.wrongFix;
    _fixed.add(e.at);
    _picking = null;
    return SpotFix.fixed;
  }
}
