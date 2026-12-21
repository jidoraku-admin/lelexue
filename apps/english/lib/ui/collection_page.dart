import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/collection_store.dart';
import '../domain/boss_decoration.dart';
import '../domain/chest.dart';
import '../domain/collection_content.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import '../domain/word_card_album.dart';
import 'badge_wall_page.dart';

/// 收集页：词卡图鉴（14.2）、徽章墙（14.3）、装饰（14.4）、宝箱（14.5）、技能卡（14.6）。
/// 全部来自学习进度；没有花钱入口，宝箱不能买、不能用积分换。
class CollectionPage extends StatefulWidget {
  const CollectionPage({
    super.key,
    required this.unit,
    required this.progress,
    this.store = const CollectionStore(),
    this.random,
  });

  final Unit unit;
  final Progress progress;
  final CollectionStore store;

  /// 宝箱随机源，测试可注入固定种子。
  final Random? random;

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  Set<String> _opened = {};
  Set<String> _chestDecos = {};
  ChestResult? _lastResult;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final opened = await widget.store.openedUnits();
    final decos = await widget.store.chestDecorations();
    if (!mounted) return;
    setState(() {
      _opened = opened;
      _chestDecos = decos;
      _loaded = true;
    });
  }

  bool get _chestReady =>
      _loaded &&
      bossPassed(widget.unit, widget.progress) &&
      chestGranted(unit: widget.unit.code, alreadyOpened: _opened);

  Future<void> _openChest() async {
    final total = chestPool.fold<int>(0, (s, e) => s + e.weight);
    final roll = (widget.random ?? Random()).nextInt(total);
    final result = openChest(pool: chestPool, owned: _chestDecos, roll: roll);
    if (result == null) return;
    await widget.store.saveChest(
      unit: widget.unit.code,
      decorationId: result.decorationId,
    );
    if (!mounted) return;
    setState(() {
      _opened = {..._opened, widget.unit.code};
      _chestDecos = {..._chestDecos, result.decorationId};
      _lastResult = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('我的收集'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '词卡图鉴'),
              Tab(text: '徽章'),
              Tab(text: '装饰'),
              Tab(text: '宝箱'),
              Tab(text: '技能卡'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_album(), _badges(), _decorations(), _chest(), _skills()],
        ),
      ),
    );
  }

  Widget _album() {
    final cards = buildWordCardAlbum(
      widget.unit.knowledgePoints,
      knowledgePointStars(widget.progress),
    );
    final sum = summarizeAlbum(cards);
    return ListView(
      key: const ValueKey<String>('collection-album'),
      padding: const EdgeInsets.all(16),
      children: [
        Text('已点亮 ${sum.lit}/${sum.total}（彩色 ${sum.color}）'),
        const SizedBox(height: 8),
        for (final c in cards)
          LxCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                switch (c.state) {
                  AlbumCardState.locked => Icons.lock,
                  AlbumCardState.lineArt => Icons.brush,
                  AlbumCardState.color => Icons.palette,
                },
                color: c.state == AlbumCardState.locked
                    ? LxColors.textSecondary
                    : LxColors.subjectColor('english'),
              ),
              title: Text(c.name),
              subtitle: Text(switch (c.state) {
                AlbumCardState.locked => '未点亮',
                AlbumCardState.lineArt => '线条画（3★ 变彩色）',
                AlbumCardState.color => '彩色卡',
              }),
              trailing: Text('${c.stars}★'),
            ),
          ),
      ],
    );
  }

  Widget _badges() => Padding(
    key: const ValueKey<String>('collection-badges'),
    padding: const EdgeInsets.all(16),
    child: BadgeWall(
      badges: englishBadgeViews(ownedBadges(widget.progress)),
      crossAxisCount: 3,
    ),
  );

  Widget _decorations() {
    final passed = {
      if (bossPassed(widget.unit, widget.progress)) widget.unit.code,
    };
    final fixed = unlocksForPassedBosses(
      rewards: bossRewards,
      passedUnits: passed,
    ).decorationIds;
    final owned = {...fixed, ..._chestDecos};
    return ListView(
      key: const ValueKey<String>('collection-decorations'),
      padding: const EdgeInsets.all(16),
      children: [
        const Text('通过单元 Boss 解锁；宝箱里也可能有装饰。'),
        const SizedBox(height: 8),
        for (final e in decorationNames.entries)
          LxCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                owned.contains(e.key) ? Icons.home_work : Icons.lock_outline,
                color: owned.contains(e.key)
                    ? LxColors.subjectColor('english')
                    : LxColors.textSecondary,
              ),
              title: Text(e.value),
              subtitle: Text(owned.contains(e.key) ? '已拥有' : '未获得'),
            ),
          ),
      ],
    );
  }

  Widget _chest() {
    final odds = publicOdds(chestPool);
    return ListView(
      key: const ValueKey<String>('collection-chest'),
      padding: const EdgeInsets.all(16),
      children: [
        const Text('宝箱只在单元 Boss 首次通过时送一个，只有装饰，也不能用钱或积分换。'),
        const SizedBox(height: 8),
        LxButton.primary(
          key: const ValueKey<String>('chest-open'),
          label: _chestReady ? '开启宝箱' : '暂无可开启的宝箱',
          onPressed: _chestReady ? _openChest : null,
        ),
        if (_lastResult != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _lastResult!.isNew
                  ? '获得新装饰：${decorationNames[_lastResult!.decorationId]}'
                  : '已收藏：${decorationNames[_lastResult!.decorationId]}',
              key: const ValueKey<String>('chest-result'),
            ),
          ),
        const SizedBox(height: 16),
        const Text('公开概率'),
        LxCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final o in odds)
                  ListTile(
                    dense: true,
                    title: Text(
                      decorationNames[o.decorationId] ?? o.decorationId,
                    ),
                    trailing: Text('${(o.probability * 100).round()}%'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _skills() {
    final owned = ownedSkillCards(widget.progress);
    return ListView(
      key: const ValueKey<String>('collection-skills'),
      padding: const EdgeInsets.all(16),
      children: [
        const Text('知识点达到 2★ 获得；只在练习与复习中可用，Boss 战不可用；用卡的题目不计入星级。'),
        const SizedBox(height: 8),
        for (final p in widget.unit.knowledgePoints)
          LxCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                owned.contains(p.id) ? Icons.bolt : Icons.lock_outline,
                color: owned.contains(p.id)
                    ? LxColors.subjectColor('english')
                    : LxColors.textSecondary,
              ),
              title: Text(p.name),
              subtitle: Text(owned.contains(p.id) ? '已获得' : '2★ 后获得'),
            ),
          ),
      ],
    );
  }
}
