// 单元挑战关样板（MA-46-e，按 MA-RV-79 定稿）：第 1 单元「搭建解谜」。
// 集齐本单元知识卡（每个有学习数据的课都学完）才开放；三档自选、不排名、
// 不用倒计时与扣血；结束给一句「你刚才用到的道理」。不改掌握判定、星级、经验。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../build/build_judge.dart';
import '../build/build_page.dart';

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
        appBar: AppBar(
          title: const Text(
            '单元挑战：搭建解谜',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Center(child: Mascot(MascotPose.cheer, size: 120)),
            const SizedBox(height: 8),
            const Text(
              '选一档玩吧，按自己的节奏来。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: LxColors.text,
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < challengeTierNames.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: LxButton.subject(
                  'math',
                  key: Key('challenge-tier-$i'),
                  label: challengeTierNames[i],
                  onPressed: () => setState(() => _tier = i),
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
