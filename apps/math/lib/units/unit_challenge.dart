// 单元挑战关样板（MA-46-e，按 MA-RV-79 定稿）：第 1 单元「搭建解谜」。
// 集齐本单元知识卡（每个有学习数据的课都学完）才开放；三档自选、不排名、
// 不用倒计时与扣血；结束给一句「你刚才用到的道理」。不改掌握判定、星级、经验。
import 'package:material_ui/material_ui.dart';

import '../build/build_judge.dart';
import '../build/build_page.dart';

/// 挑战关已做样板的单元（目前只有第 1 单元，有搭建题）。
const int challengeUnitNo = 1;

/// 三档（自选）：每档取搭建题数据里连续 4 题。
const List<String> challengeTierNames = ['轻松档', '普通档', '挑战档'];

/// 集齐知识卡：本单元有学习数据的课都已学完，且至少有一张卡。
bool unitCardsComplete(
  Set<String> learned,
  Iterable<String> lessonIdsWithLearn,
) {
  final ids = lessonIdsWithLearn.toList();
  return ids.isNotEmpty && ids.every(learned.contains);
}

/// 按档取题；题数不足时返回尽量多的题。
List<BuildItem> tierItems(List<BuildItem> all, int tier) {
  final start = tier * 4;
  if (start >= all.length) return const [];
  final end = start + 4 > all.length ? all.length : start + 4;
  return all.sublist(start, end);
}

/// 游戏结束时的一句「你刚才用到的道理」。
const String challengeTruth = '你刚才用到的道理：同一堆积木，从正面、上面看，样子不一样；把几个视图合起来想，就能搭出来。';

class UnitChallengePage extends StatefulWidget {
  const UnitChallengePage({super.key, required this.items});
  final List<BuildItem> items;

  @override
  State<UnitChallengePage> createState() => _UnitChallengePageState();
}

class _UnitChallengePageState extends State<UnitChallengePage> {
  int? _tier;

  @override
  Widget build(BuildContext context) {
    final tier = _tier;
    if (tier == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('单元挑战：搭建解谜')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('选一档玩吧，按自己的节奏来。'),
            const SizedBox(height: 12),
            for (var i = 0; i < challengeTierNames.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  key: Key('challenge-tier-$i'),
                  onPressed: () => setState(() => _tier = i),
                  child: Text(challengeTierNames[i]),
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('搭建解谜 · ${challengeTierNames[tier]}')),
      body: BuildPracticePage(
        key: Key('challenge-run-$tier'),
        items: tierItems(widget.items, tier),
        closingText: challengeTruth,
      ),
    );
  }
}
