// CH-86 要求页 01：字卡拆字拼字会话（纯 Dart，规则、判定、上报）。
// 拼错不扣分、不限次数；错两次高亮答案；答错过的字排到队尾再来一次；无计时。

import 'package:shared/game_kit/game_kit.dart';

import 'char_build_data.dart';
import 'workshop.dart' show WorkshopTier;

enum CharBuildOutcome { correct, wrong }

class CharBuildSession {
  CharBuildSession(
    List<CharBuildItem> items,
    this.onAnswer, {
    this.tier = WorkshopTier.standard,
    DateTime Function()? clock,
  }) : _queue = List.of(items),
       _clock = clock ?? DateTime.now {
    if (items.isEmpty) throw ArgumentError('至少一个字');
    _since = _clock();
  }

  final AnswerReporter onAnswer;
  final WorkshopTier tier;
  final DateTime Function() _clock;
  final List<CharBuildItem> _queue;
  late DateTime _since;
  int _index = 0;
  int _wrong = 0;
  bool _requeued = false;
  final Set<String> _retried = {};
  final List<CharBuildItem> _built = [];

  /// 当前字；全部完成后为 null。
  CharBuildItem? get current => _index >= _queue.length ? null : _queue[_index];
  bool get isDone => current == null;

  /// 当前字已拼错的次数。
  int get wrongCount => _wrong;

  /// 错两次后高亮答案。
  bool get highlightAnswer => !isDone && _wrong >= 2;

  /// 已拼出的字（按完成顺序，去重）。
  List<CharBuildItem> get built => List.unmodifiable(_built);

  int get total => _queue.length;
  int get step => _index;

  /// 提交当前字的摆放：槽位 id → 部件字。
  CharBuildOutcome submit(String itemId, Map<String, String> placement) {
    final item = current;
    if (item == null) throw StateError('已全部完成');
    if (item.id != itemId) throw ArgumentError('不是当前字：$itemId');
    final sol = item.solution;
    final ok =
        placement.length == sol.length &&
        sol.entries.every((e) => placement[e.key] == e.value);
    final now = _clock();
    onAnswer(
      GameAnswer(
        itemId: item.id,
        correct: ok,
        durationMs: now.difference(_since).inMilliseconds,
      ),
    );
    _since = now;
    if (!ok) {
      _wrong++;
      return CharBuildOutcome.wrong;
    }
    if (!_built.any((b) => b.id == item.id)) _built.add(item);
    // 拼错过的字，队尾再来一次（只一次，不循环惩罚）。
    if (_wrong > 0 && _retried.add(item.id)) _queue.add(item);
    _requeued = _wrong > 0;
    _wrong = 0;
    _index++;
    return CharBuildOutcome.correct;
  }

  /// 刚完成的字是否因拼错过而排到了队尾。
  bool get lastRequeued => _requeued;

  /// 当前字的候选部件：标准、基础档只给本字部件加数据里的干扰块；
  /// 提高档再混入 [pool] 里其他字的部件（本课其他字的部件，自己找）。
  List<String> candidatesFor(CharBuildItem item, List<CharBuildItem> pool) {
    final out = <String>[for (final p in item.parts) p.text, ...item.distractors];
    if (tier == WorkshopTier.advanced) {
      for (final o in pool) {
        if (o.id == item.id) continue;
        for (final p in o.parts) {
          if (!out.contains(p.text) && out.length < item.parts.length + 5) {
            out.add(p.text);
          }
        }
      }
    }
    return out;
  }

  /// 基础档：落点有提示框。
  bool get showSlotHints => tier == WorkshopTier.basic;
}
