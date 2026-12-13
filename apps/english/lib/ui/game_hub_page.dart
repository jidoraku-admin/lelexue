import 'package:material_ui/material_ui.dart';

import 'dialogue_branch_page.dart';
import 'falling_game_page.dart';
import 'gate_page.dart';
import 'guess_game_page.dart';
import 'word_uno_page.dart';
import 'match_game_page.dart';
import 'read_along_page.dart';
import 'recognize_game_page.dart';
import 'ruin_page.dart';
import 'shop_page.dart';
import 'treasure_page.dart';

/// 游戏大厅：同一个单元的词，用不同的玩法来练。玩家自己选。
class GameHubPage extends StatelessWidget {
  const GameHubPage({super.key, required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final games = [
      _Game(
        title: '20 个问题',
        desc: '用「是/否」问题缩小范围，猜出系统想的单词。',
        icon: Icons.help_outline,
        page: GuessGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '单词 UNO',
        desc: '出与顶牌同色、或是它另一半的牌，先出完者胜。',
        icon: Icons.style,
        page: WordUnoPage(assetPath: assetPath),
      ),
      _Game(
        title: '翻卡配对',
        desc: '翻开两张牌，找出英文和中文的一对。',
        icon: Icons.grid_view,
        page: MatchGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '青蛙吃虫',
        desc: '看中文提示，点中正确的单词虫子。',
        icon: Icons.pest_control,
        page: FallingGamePage(assetPath: assetPath, kind: FallingKind.frog),
      ),
      _Game(
        title: '看图选词',
        desc: '看图，从几个单词里选出对的那一个。',
        icon: Icons.image_search,
        page: RecognizeGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '机关门',
        desc: '用句型转换题闯过守卫，打开机关门。',
        icon: Icons.door_front_door,
        page: GatePage(assetPath: assetPath),
      ),
      _Game(
        title: '跟读',
        desc: '听示范、录下自己的声音再回放，自己判断像不像。录音不上传。',
        icon: Icons.mic,
        page: ReadAlongGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '商店交易',
        desc: '在店里选对词，和店员做成买卖。',
        icon: Icons.storefront,
        page: ShopPage(assetPath: assetPath),
      ),
      _Game(
        title: '对话分支',
        desc: '选对回应，让对话顺利聊下去。',
        icon: Icons.forum,
        page: DialogueBranchPage(assetPath: assetPath),
      ),
      _Game(
        title: '寻宝配对',
        desc: '听音频，找出对应的宝藏。',
        icon: Icons.diamond,
        page: TreasurePage(assetPath: assetPath),
      ),
      _Game(
        title: '遗迹修复',
        desc: '复习旧知识，把遗迹一处处修好。',
        icon: Icons.account_balance,
        page: RuinPage(assetPath: assetPath),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('游戏大厅')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final g in games)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Icon(g.icon)),
                title: Text(g.title),
                subtitle: Text(g.desc),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => g.page)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Game {
  const _Game({
    required this.title,
    required this.desc,
    required this.icon,
    required this.page,
  });

  final String title;
  final String desc;
  final IconData icon;
  final Widget page;
}
