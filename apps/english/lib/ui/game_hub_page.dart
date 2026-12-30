import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/read_along/read_along_consent.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../domain/gate_round.dart';
import '../domain/word_art_index.dart' show wordArtAssetFor;
import '../domain/dialogue_question.dart';
import '../domain/identity_service_config.dart';
import '../domain/learn_content.dart';
import '../domain/lesson_play.dart';
import '../domain/read_along_consent_store.dart';
import 'word_icon.dart';

import 'cover_word_page.dart';
import 'dialogue_branch_page.dart';
import 'frog_pond_game_page.dart';
import 'dialogue_play_page.dart';
import 'match_clear_page.dart';
import 'ruin_puzzle_page.dart';
import 'exam_hall_page.dart';
import 'guess_sort_page.dart';
import 'gate_page.dart';
import 'guess_game_page.dart';
import 'english_session.dart';
import 'listen_place_page.dart';
import 'parent_login_page.dart';
import 'sentence_blocks_page.dart';
import 'shop_stall_page.dart';
import 'word_drag_page.dart';
import 'word_uno_page.dart';
import 'match_game_page.dart';
import 'read_along_page.dart';

import 'package:shared/core/user_id.dart';

import 'read_along_score_page.dart';
import 'recognize_game_page.dart';
import 'ruin_fix_page.dart';
import '../domain/ruin_fix_round.dart';
import 'shop_page.dart';
import 'treasure_match_page.dart';

/// 游戏大厅：同一个单元的词，用不同的玩法来练。玩家自己选。
class GameHubPage extends StatefulWidget {
  const GameHubPage({super.key, required this.assetPath});

  final String assetPath;

  @override
  State<GameHubPage> createState() => _GameHubPageState();
}

class _GameHubPageState extends State<GameHubPage> {
  /// 依赖单元题库的游戏：题库缺失或为空时不在列表出现（EN-T-236②）。
  Set<String>? _empty;

  /// 真玩评分不合格、已下线的小游戏标题（lesson_play.json 的 hubOffline，EN-T-513）。
  Set<String> _offline = const {};

  /// 按单元存数据的游戏：本单元没有数据时灰掉并写「敬请期待」（EN-T-392①）。
  Set<String> _comingSoon = {..._unitDataGames.keys};

  String get assetPath => widget.assetPath;

  /// 整句跟读的评分服务：探测本平台本机识别通道（Web 或无原生实现则为「不支持」，页面退回自己点读）。
  /// 授权来源是本机的监护人授权记录：只有家长账号登录后才能开启，未授权不录音（EN-T-374）。
  ReadAlongService? _readAlong;

  /// 本机能不能给整句跟读打分（或家长授权后能打分）。不能时「整句跟读」移出游戏列表，
  /// 开口读的练习由「跟读」（听示范、录自己的声音回放、自己对比）承担（EN-T-660，不判对错）。
  bool _readAlongScorable = false;
  final ReadAlongConsentStore _consent = ReadAlongConsentStore();
  String? _studentId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _studentId = EnglishSession.identityOf(context).userId;
  }

  /// 打开家长登录；家长账号登录成功才写入授权。返回是否已授权。
  Future<bool> _authorizeByGuardian() async {
    final id = _studentId;
    if (id == null) return false;
    final c = createParentLoginController();
    if (c == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('家长登录暂未开放')));
      return false;
    }
    var granted = false;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => ParentLoginPage(
          controller: c,
          onSuccess: (ok) async {
            granted = await _consent.grantByGuardian(
              id,
              guardianLoggedIn: ok.kind == 'PARENT',
            );
            if (routeContext.mounted) Navigator.of(routeContext).pop();
          },
        ),
      ),
    );
    return granted;
  }

  @override
  void initState() {
    super.initState();
    _probe();
    _initReadAlong();
  }

  Future<void> _initReadAlong() async {
    try {
      final s = await createReadAlongService(
        consent: _consent.sourceFor(() => _studentId),
      );
      final a = await s.availability();
      if (!mounted) return;
      setState(() {
        _readAlong = s;
        _readAlongScorable =
            a == ReadAlongAvailability.available ||
            a == ReadAlongAvailability.notAuthorized;
      });
    } catch (_) {
      // 探测失败：保持 null，页面走「听示范、自己点读」。
    }
  }

  Future<bool> _hasQuestions(String path, int Function(String) count) async {
    try {
      return count(await englishBundle.loadString(path)) > 0;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _hasShopGoods() async {
    final key = ShopPage.unitKeyFor(assetPath);
    final c = await loadLearnContent(key);
    final sellable = await _ShopSellable.of(key);
    return (c?.vocab ?? const [])
            .where(
              (v) =>
                  (hasDedicatedIcon(v.en) || wordArtAssetFor(v.en) != null) &&
                  sellable.contains(v.en.toLowerCase()),
            )
            .length >=
        3;
  }

  Future<void> _probe() async {
    final checks = <String, Future<bool>>{
      '机关门': _hasQuestions(
        GatePage.dataPathFor(assetPath),
        (s) => gateDoorsFromJson(
          jsonDecode(s) as Map<String, dynamic>,
          GatePage.unitKeyFor(assetPath),
        ).length,
      ),
      '商店交易': _hasShopGoods(),
      '对话分支': _hasQuestions(
        DialogueBranchPage.bankPathFor(assetPath),
        (s) => parseDialogueBank(s).length,
      ),
      '寻宝配对': _hasQuestions(
        TreasureMatchPage.dataPathFor(assetPath),
        (s) =>
            (((jsonDecode(s) as Map)['units']
                        as Map?)?[TreasureMatchPage.unitKeyFor(assetPath)]
                    as Map?)?['words']
                ?.length ??
            0,
      ),
      '遗迹修复': _hasQuestions(
        RuinFixPage.dataPathFor(assetPath),
        (s) => ruinSlabsFromJson(
          jsonDecode(s) as Map<String, dynamic>,
          RuinFixPage.unitKeyFor(assetPath),
        ).length,
      ),
    };
    final empty = <String>{};
    for (final e in checks.entries) {
      if (!await e.value) empty.add(e.key);
    }
    final soon = <String>{};
    final unitKey = assetPath
        .substring(assetPath.lastIndexOf('/') + 1)
        .replaceAll('.json', '');
    final dir = assetPath.substring(0, assetPath.lastIndexOf('/') + 1);
    for (final e in _unitDataGames.entries) {
      var has = false;
      try {
        final j = jsonDecode(await englishBundle.loadString('$dir${e.value}'));
        final u = (j as Map)['units'];
        final unit = u is Map ? u[unitKey] : null;
        has = unit is Map && unit.isNotEmpty;
      } catch (_) {}
      if (!has) soon.add(e.key);
    }
    var offline = const <String>{};
    try {
      offline = parseHubOffline(
        await englishBundle.loadString(
          englishVolumeFile(
            'assets/data/lesson_play.json',
            'data',
            'lesson_play.json',
          ),
        ),
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _empty = empty;
      _comingSoon = soon;
      _offline = offline;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = [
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
        title: '词卡拖拼',
        desc: '听到词，把字母块拖进空格拼出来，拼对的块越多图标越长大。',
        icon: Icons.spellcheck,
        page: WordDragPage(assetPath: assetPath),
      ),
      _Game(
        title: '句子积木',
        desc: '把词块拖成一整句，拼对听整句朗读，顺序错了句子读不通。',
        icon: Icons.view_module,
        page: SentenceBlocksPage(assetPath: assetPath),
      ),
      _Game(
        title: '听音摆放',
        desc: '听句子或单词，把物品拖到场景里的对应位置，摆错了可以重摆。',
        icon: Icons.touch_app,
        page: ListenPlacePage(assetPath: assetPath),
      ),
      _Game(
        title: '摆摊找零',
        desc: '听顾客要什么，把货拖到柜台里摆好，数量要对。',
        icon: Icons.point_of_sale,
        page: ShopStallPage(assetPath: assetPath),
      ),
      _Game(
        title: '对话摆演',
        desc: '扮演场景里的角色，选对回应把对话演完；选错也会有有趣的结果。',
        icon: Icons.theater_comedy,
        page: DialoguePlayPage(assetPath: assetPath),
      ),
      _Game(
        title: '消除配对',
        desc: '点一张牌再点旁边的搭档，中英配成一对就消除并读音。',
        icon: Icons.grid_view,
        page: MatchClearPage(assetPath: assetPath),
      ),
      _Game(
        title: '拼修复',
        desc: '遗迹石板碎了，把碎片句拖回正确顺序，修好整段话。',
        icon: Icons.extension,
        page: RuinPuzzlePage(assetPath: assetPath),
      ),
      _Game(
        title: '分拣篮',
        desc: '把词拖进对应的篮子，边分边听读音。',
        icon: Icons.shopping_basket,
        page: GuessSortPage(assetPath: assetPath),
      ),
      _Game(
        title: '考场切磋',
        desc: '本单元考场：拼词、拼句、听音摆放一路过五式，越考越难，通过后带走本局学到的内容。',
        icon: Icons.school,
        page: ExamHallPage(assetPath: assetPath),
      ),
      _Game(
        title: '青蛙吃虫',
        desc: '看中文提示，点中荷叶上正确的单词虫子（虫子不会动）。',
        icon: Icons.pest_control,
        page: FrogPondGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '看图选词',
        desc: '看图，从几个单词里选出对的那一个。',
        icon: Icons.image_search,
        page: RecognizeGamePage(assetPath: assetPath),
      ),
      _Game(
        title: '遮词自测',
        desc: '遮住英文：看中文和图把单词拼出来；遮住中文：看英文按图选意思。一局 6 个词。',
        icon: Icons.visibility_off,
        page: CoverWordPage(assetPath: assetPath),
      ),
      _Game(
        title: '机关门',
        desc: '看门上的图和门牌句型，选对钥匙打开机关门。',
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
        title: '整句跟读',
        desc: '听示范、读一句，设备上听一听给你「像几成」的鼓励。录音不上传、不保存。',
        icon: Icons.record_voice_over,
        // 本机识别引擎由 createReadAlongService 探测；未授权或无引擎时页面退回「听示范、自己点读」。
        page: ReadAlongScorePage(
          assetPath: assetPath,
          service: _readAlong,
          userId: _studentId == null ? null : UserId(_studentId!),
          onGuardianAuthorize: _studentId == null ? null : _authorizeByGuardian,
        ),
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
        desc: '宝藏地图两站：先听音找图，再看词找图，挖出 9 颗宝石。',
        icon: Icons.diamond,
        page: TreasureMatchPage(assetPath: assetPath),
      ),
      _Game(
        title: '遗迹修复',
        desc: '石板上的对话缺了几句，选回正确的句子，把遗迹修好。',
        icon: Icons.account_balance,
        page: RuinFixPage(assetPath: assetPath),
      ),
    ];
    final empty = _empty;
    // 探测完成前，只显示不依赖题库的游戏；之后隐藏题库为空的游戏。
    final games = [
      for (final g in all)
        if (empty == null
            ? !_bankGames.contains(g.title)
            : !empty.contains(g.title))
          g,
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('游戏大厅'),
        actions: [
          IconButton(
            key: const Key('hub-caption-settings'),
            tooltip: '听力字幕设置',
            icon: const Icon(Icons.closed_caption_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('听力设置'),
                content: CaptionSwitchTile(settings: englishCaptions),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('好了'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // EN-T-505：本单元没有数据的游戏不显示。
          for (final g in games.where(
            (g) =>
                !_comingSoon.contains(g.title) &&
                !_offline.contains(g.title) &&
                (g.title != '整句跟读' || _readAlongScorable),
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LxCard(
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => g.page)),
                child: Opacity(
                  opacity: 1,
                  child: Row(
                    children: [
                      CircleAvatar(child: Icon(g.icon)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              g.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(g.desc),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _unitDataGames = {
  '听音摆放': 'listen_place.json',
  '摆摊找零': 'shop_stall.json',
  '分拣篮': 'guess_sort.json',
  '整句跟读': 'read_along_score.json',
};

const _bankGames = {'机关门', '商店交易', '对话分支', '寻宝配对', '遗迹修复'};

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

class _ShopSellable {
  static Future<Set<String>> of(String unitKey) => sellableGoods(unitKey);
}
