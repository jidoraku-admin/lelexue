import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/match_session.dart';
import 'package:shared/game_kit/game_kit.dart';

// CH-18-a：脚本化试玩（非真人，0069）。
// 模拟「新手」的首局：先答错一次、重试、通关，再开第二局。
// 指标是代理指标：首次答对所需点击数、答错后可重试、通关率、再玩一局可行。
// 只能说明流程可玩，不能替代真人对「成就感」的判断（0069 第 4 条）。
ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('脚本化试玩：首局错一次后重试，通关；再玩一局仍可通关', () {
    final answers = <GameAnswer>[];
    var now = DateTime(2026, 12, 11, 9);
    MatchSession newSession() => MatchSession(
      buildMatchConfig(loadData(), answers.add),
      clock: () => now,
    );

    var s = newSession();
    var taps = 0;
    int rightOf(String id) => s.rightItems.indexWhere((it) => it.id == id);

    // 先故意选错一次（代表新手试探）。
    final wrongIdx = s.rightItems.indexWhere(
      (it) => it.id != s.leftItems[0].id,
    );
    s.tap(MatchSide.left, 0);
    s.tap(MatchSide.right, wrongIdx);
    taps += 2;
    now = now.add(const Duration(seconds: 3));
    expect(answers.single.correct, isFalse);
    expect(s.matchedCount, 0, reason: '答错不应锁定');
    expect(s.selectedLeft, isNull, reason: '答错后应可直接重试');

    // 重试直到全部配对，记录首次答对时的累计点击数。
    int? tapsToFirstCorrect;
    for (var i = 0; i < s.leftItems.length; i++) {
      s.tap(MatchSide.left, i);
      final out = s.tap(MatchSide.right, rightOf(s.leftItems[i].id));
      taps += 2;
      now = now.add(const Duration(seconds: 3));
      expect(out, MatchOutcome.correct);
      tapsToFirstCorrect ??= taps;
    }
    expect(s.isComplete, isTrue, reason: '首局通关');
    // 每次点击按 1.5 秒计，首次答对须在 2 分钟内。
    expect(tapsToFirstCorrect! * 1.5, lessThanOrEqualTo(120));
    expect(answers.where((a) => !a.correct).length, 1);

    // 再玩一局：新会话从零开始，且可再次通关。
    s = newSession();
    expect(s.matchedCount, 0);
    for (var i = 0; i < s.leftItems.length; i++) {
      s.tap(MatchSide.left, i);
      s.tap(MatchSide.right, rightOf(s.leftItems[i].id));
    }
    expect(s.isComplete, isTrue, reason: '再玩一局');
  });
}
