import '../../content/option_shuffle.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../lesson_picture.dart';

import '../../content/recipe_data.dart';
import '../../learn/challenge_progress.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'recipe_bench.dart';

/// 「实验配方」闯关页（C-IN-15）：按正确步骤完成虚拟实验。
/// 无倒计时、无扣血、无排名；选错只给温和文字再回到该步；游戏结束给「你刚才用到的道理」。
/// 提高档连续选错 2 次自动降为标准档并给提示（设计「不累」第 5 条）。
/// [onlySteps] 非空时为错题回收小关：只重做这些步骤，做对后从待回收中移除。
class RecipePage extends StatefulWidget {
  const RecipePage({
    super.key,
    required this.recipe,
    required this.progress,
    this.onlySteps,
  });

  final Recipe recipe;
  final ChallengeProgress progress;
  final Set<String>? onlySteps;

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _tailKey = GlobalKey();
  RecipeTier? _tier;
  int _index = 0;
  bool _hintShown = false;
  int _streakWrong = 0;
  String? _message;
  String? _lastWhy;
  bool _done = false;
  // 最后一步是真操作时，先停在做完的台面上看结果，再点「看总结」进结算。
  bool _pendingFinish = false;
  final Set<String> _missed = {};
  bool _downgraded = false;

  // 真操作步骤的台面状态、本步已做完的操作数、点选中的卡。
  Map<String, String> _bench = {};
  final Set<int> _doneOps = {};
  int get _opIdx => _doneOps.length;
  String? _selected;

  // 做错后：台面上的出事标记、要提示的位置、本步已用掉的干扰卡。
  RecipeMishap? _mishap;
  String? _flashZone;
  bool _isMishapMsg = false;
  final Set<String> _burned = {};

  late final List<RecipeStep> _steps = [
    for (final s in widget.recipe.steps)
      if (widget.onlySteps == null || widget.onlySteps!.contains(s.id)) s,
  ];

  bool get _recycle => widget.onlySteps != null;

  /// 台面状态 ＝ 初始 ＋ 配方里排在该步之前的所有操作的效果（错题回收时前面的步骤视为已做完）。
  Map<String, String> _benchBefore(RecipeStep s) {
    final out = {...widget.recipe.benchInit};
    for (final x in widget.recipe.steps) {
      if (x.id == s.id) break;
      for (final o in x.ops) {
        out.addAll(o.effect);
      }
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    if (_steps.isNotEmpty) _bench = _benchBefore(_steps[0]);
  }

  List<String> _options(RecipeStep s, int index) {
    final all = [...s.wrongs, if (_tier == RecipeTier.advanced) s.distractor];
    // 正确项位置按步骤 id 种子洗牌，避免总在固定位置。
    all.add(s.correct);
    // C-IN-70：按步骤在配方中的序号轮转正确项位置，8 步 3 选项时每位 2～3 步。
    final slot = widget.recipe.steps.indexOf(s);
    final sh = placeOptions(s.id, all, all.length - 1, slot < 0 ? index : slot);
    return sh.options;
  }

  Future<void> _pick(RecipeStep s, String option) async {
    if (option == s.correct) {
      await _stepDone(s);
      return;
    }
    await _wrong(s, s.nudge);
  }

  Future<void> _stepDone(RecipeStep s) async {
    setState(() {
      _lastWhy = s.why;
      _message = null;
      _hintShown = _tier == RecipeTier.basic;
      _streakWrong = 0;
      _downgraded = false;
      _selected = null;
      _doneOps.clear();
      _burned.clear();
      _mishap = null;
      _flashZone = null;
      _isMishapMsg = false;
      _index++;
      if (_index < _steps.length) _bench = _benchBefore(_steps[_index]);
    });
    if (_index >= _steps.length) {
      if (_recycle) {
        await widget.progress.clearWrong(
          widget.recipe.lessonShortId,
          _steps.map((e) => e.id),
        );
      } else {
        await widget.progress.markCleared(
          widget.recipe.lessonShortId,
          _tier!.name,
        );
      }
      if (mounted) {
        final lastHandsOn = _steps.isNotEmpty && _steps.last.handsOn;
        setState(() {
          if (lastHandsOn) {
            _pendingFinish = true;
          } else {
            _done = true;
          }
        });
      }
    }
  }

  /// 做错：只给温和方向提示，记入错题，不扣分，原地可重试。
  Future<void> _wrong(
    RecipeStep s,
    String msg, {
    RecipeMishap? mishap,
    String? flashZone,
    String? burnCard,
  }) async {
    await widget.progress.addWrong(widget.recipe.lessonShortId, s.id);
    if (!mounted) return;
    setState(() {
      _missed.add(s.id);
      _streakWrong++;
      _message = msg;
      _selected = null;
      _mishap = mishap;
      _isMishapMsg = mishap != null;
      _flashZone = flashZone;
      if (burnCard != null) _burned.add(burnCard);
      if (_tier == RecipeTier.advanced && _streakWrong >= 2) {
        _tier = RecipeTier.standard;
        _hintShown = true;
        _downgraded = true;
        _streakWrong = 0;
      }
    });
  }

  /// 把 [card] 放到台面位置 [zone]（拖放或点选后点位置都走这里）。
  Future<void> _drop(RecipeStep s, String card, String zone) async {
    final undone = [
      for (var i = 0; i < s.ops.length; i++)
        if (!_doneOps.contains(i)) i,
    ];
    if (undone.isEmpty) return;
    final candidates = s.anyOrder ? undone : [undone.first];
    for (final i in candidates) {
      final op = s.ops[i];
      if (card == op.card && zone == op.zone) {
        setState(() {
          _bench = {..._bench, ...op.effect};
          _doneOps.add(i);
          _message = null;
          _selected = null;
          _mishap = null;
          _flashZone = null;
          _isMishapMsg = false;
        });
        if (_doneOps.length >= s.ops.length) await _stepDone(s);
        return;
      }
    }
    for (final d in s.decoys) {
      if (d.label == card) {
        return _wrong(
          s,
          d.nudge ?? s.nudge,
          mishap: RecipeMishap(
            text: d.mishap ?? '出事了',
            at: recipeZoneRect(zone, _bench),
          ),
          burnCard: d.label,
        );
      }
    }
    final later = s.ops.indexWhere((o) => o.card == card);
    if (later >= 0 && _doneOps.contains(later)) {
      return _wrong(s, '这一步已经做过了，看看接下来该做什么。');
    }
    if (later >= 0 && !candidates.contains(later)) {
      return _wrong(s, '这张卡要等前面的步骤做完再用，先想想现在该做什么。');
    }
    if (later >= 0) {
      // 卡对了，位置不对：把该放的位置亮出来。
      return _wrong(
        s,
        '这张卡该放在「${recipeZoneLabels[s.ops[later].zone] ?? s.ops[later].zone}」，已经帮你标出来了。',
        flashZone: s.ops[later].zone,
      );
    }
    return _wrong(s, '这张卡该放在别的位置，看看台面上哪里需要它。');
  }

  /// 本步要摆出来的卡：操作卡＋干扰卡（基础/标准 2 张，提高 3 张），位置按步骤序号轮转。
  List<String> _cards(RecipeStep s) {
    final decoys = [
      for (final d in s.decoys.take(_tier == RecipeTier.advanced ? 3 : 2))
        d.label,
    ];
    final all = [for (final o in s.ops) o.card, ...decoys];
    final slot = widget.recipe.steps.indexOf(s);
    final k = (slot < 0 ? 0 : slot) % all.length;
    return [...all.sublist(k), ...all.sublist(0, k)];
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    return LessonScaffold(
      subject: 'chemistry',
      title: _recycle ? '错题回收 · ${r.title}' : r.title,
      report: ChemReportButton(
        targetId: _recycle ? '错题回收 · ${r.title}' : r.title,
      ),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      body: _tier == null
          ? _buildTierChoice(r)
          : _done
          ? _buildDone(r)
          : _pendingFinish
          ? _buildFinish(r)
          : _buildStep(),
    );
  }

  /// 闯关入口页（共用 [LessonStepsLayout]）：第一屏是本课现象画面 + 关名与一句介绍，
  /// 下面是三档（自选，不排名）的 [LessonCard]；没有本课图时退回单元图、再退回学科渐变。
  Widget _buildTierChoice(Recipe r) {
    final um = RegExp(r'^u0?(\d+)\.').firstMatch(r.lessonShortId);
    final img =
        chemLessonPicture(
          context,
          r.lessonShortId,
          alignment: Alignment.bottomCenter,
        ) ??
        (um == null
            ? null
            : SceneAssets.unit('chemistry', int.parse(um.group(1)!)));
    return LessonStepsLayout(
      art: LessonStepsLayout.artImage(
        'chemistry',
        img,
        key: const Key('recipe-art'),
      ),
      heading: KeyedSubtree(
        key: const Key('recipe-intro'),
        child: LessonStepsLayout.headingText(
          ordinal: '闯一闯 · 选一档（自选，不排名）',
          title: r.title,
          goal: r.intro,
        ),
      ),
      steps: [
        for (final t in RecipeTier.values)
          KeyedSubtree(
            key: Key('recipe-tier-${t.name}'),
            child: LessonCard(
              subject: 'chemistry',
              lead: LessonCard.iconBlock('chemistry', Icons.flag_rounded),
              title: t.label,
              trailing: '去闯关',
              onTap: () => setState(() {
                _tier = t;
                _hintShown = t == RecipeTier.basic;
              }),
            ),
          ),
      ],
    );
  }

  /// 矮屏手机上放不下时，自动滚到提示和卡片处（只在它们不在屏幕里时才滚，滚得最少）。
  void _revealTail() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _tailKey.currentContext;
      if (!mounted || c == null) return;
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 150),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  Widget _buildStep() {
    final s = _steps[_index];
    final tier = _tier!;
    if (s.handsOn) _revealTail();
    return SingleChildScrollView(
      controller: _scroll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${_index + 1} / ${_steps.length} 步',
            key: const Key('recipe-progress'),
            style: const TextStyle(color: LxColors.text),
          ),
          if (_lastWhy != null) ...[
            const SizedBox(height: 4),
            Text(
              '做对了 ✓ $_lastWhy',
              key: const Key('recipe-last-why'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: LxColors.text, fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          LxCard(
            large: true,
            child: Text(
              s.prompt,
              key: const Key('recipe-prompt'),
              style: TextStyle(
                fontSize: s.handsOn ? 16 : 18,
                fontWeight: FontWeight.bold,
                color: LxColors.text,
              ),
            ),
          ),
          SizedBox(height: s.handsOn ? 6 : 12),
          if (s.handsOn)
            ..._handsOn(s)
          else
            for (final o in _options(s, _index))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ChoiceTile(
                  subject: 'chemistry',
                  label: o,
                  onTap: () => _pick(s, o),
                ),
              ),
          if (_downgraded)
            const Text(
              '已为你换成标准档，提示已打开，慢慢来。',
              key: Key('recipe-downgraded'),
              style: TextStyle(color: LxColors.text),
            ),
          if (!s.handsOn) ..._messageCard(),
          if (_hintShown)
            Text(
              // 数据里有的提示本身已带「想一想：」，不再重复加前缀。
              '想一想：${s.hint.replaceFirst(RegExp(r'^想一想[：:]\s*'), '')}',
              key: const Key('recipe-hint'),
              style: const TextStyle(color: LxColors.text),
            )
          else if (tier == RecipeTier.standard)
            LxButton.secondary(
              key: const Key('recipe-hint-button'),
              label: '看提示',
              expand: false,
              onPressed: () => setState(() => _hintShown = true),
            ),
        ],
      ),
    );
  }

  List<Widget> _messageCard() {
    if (_message == null) return const [];
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: LxCard(
          color: _isMishapMsg ? const Color(0xFFFFEBEE) : LxColors.explainBg,
          padding: const EdgeInsets.all(8),
          child: Text(
            _isMishapMsg ? '出事了：$_message' : '提示：$_message',
            key: const Key('recipe-nudge'),
            style: const TextStyle(color: LxColors.text),
          ),
        ),
      ),
    ];
  }

  /// 真操作：台面＋卡片。拖卡到台面位置，或先点卡再点位置。
  List<Widget> _handsOn(RecipeStep s) {
    final zones = {for (final o in s.ops) o.zone};
    final done = {for (final i in _doneOps) s.ops[i].card};
    return [
      Text(
        '做法：把卡片拖到台面的虚线框里（也可以先点卡片，再点虚线框）。'
        '${s.ops.length > 1 ? '这一步要做 ${s.ops.length} 个动作，已做 $_opIdx 个。' : ''}',
        key: const Key('recipe-how'),
        style: const TextStyle(color: LxColors.text, fontSize: 12),
      ),
      const SizedBox(height: 4),
      LayoutBuilder(
        builder: (context, box) {
          // 台面高度不超过屏幕高度的约 28%，矮屏手机上卡片和提示才不用滚动。
          // 宽屏（电脑）有地方，台面放大到屏高的一半，示意图和标签才看得清。
          final media = MediaQuery.sizeOf(context);
          final screenH = media.height;
          // 电脑上台面撑满主区：屏高减去上面的标题、步骤说明和下面的卡片区。
          final maxH = media.width >= 900
              ? (screenH - 430).clamp(340.0, 900.0)
              : media.width >= 700
              ? screenH * 0.5
              : (screenH < 1000 ? screenH * 0.28 : double.infinity);
          final w = box.maxWidth
              .clamp(0.0, maxH * recipeBenchSize.width / recipeBenchSize.height)
              .toDouble();
          final k = w / recipeBenchSize.width;
          return RepaintBoundary(
            child: Center(
              child: SizedBox(
                width: w,
                child: Stack(
                  children: [
                    RecipeBench(
                      key: const Key('recipe-bench'),
                      scene: widget.recipe.benchScene ?? 'heat',
                      state: _bench,
                      mishap: _mishap,
                    ),
                    for (final z in zones)
                      Builder(
                        builder: (_) {
                          final r = recipeZoneRect(z, _bench);
                          return Positioned(
                            left: r.left * k,
                            top: r.top * k,
                            width: r.width * k,
                            height: r.height * k,
                            child: DragTarget<String>(
                              onAcceptWithDetails: (d) => _drop(s, d.data, z),
                              builder: (context, cand, _) => GestureDetector(
                                key: Key('recipe-zone-$z'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _selected == null
                                    ? null
                                    : () => _drop(s, _selected!, z),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _flashZone == z
                                        ? const Color(0x44FF9800)
                                        : cand.isNotEmpty
                                        ? const Color(0x3326A69A)
                                        : (_selected != null
                                              ? const Color(0x1A26A69A)
                                              : null),
                                    border: Border.all(
                                      color: _flashZone == z
                                          ? const Color(0xFFFF9800)
                                          : const Color(0xFF26A69A),
                                      width: _flashZone == z ? 3.5 : 1.4,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Align(
                                    alignment: Alignment.bottomRight,
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: Text(
                                        recipeZoneLabels[z] ?? z,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF1B7F76),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      Column(
        key: _tailKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._messageCard(),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _cards(s))
                _card(c, used: done.contains(c), burned: _burned.contains(c)),
            ],
          ),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }

  Widget _card(String label, {required bool used, bool burned = false}) {
    final chosen = _selected == label;
    Widget chip(bool dragging) => Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (used || burned)
            ? const Color(0xFFE8ECEF)
            : (chosen ? const Color(0xFFD7F3EF) : Colors.white),
        border: Border.all(
          color: chosen ? const Color(0xFF26A69A) : const Color(0xFFB7C4CC),
          width: chosen ? 2 : 1.2,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        used ? '✓ $label' : (burned ? '✗ $label' : label),
        style: TextStyle(
          color: (used || burned) ? const Color(0xFF8A969E) : LxColors.text,
          fontSize: 15,
          decoration: TextDecoration.none,
        ),
      ),
    );
    if (used || burned) {
      return KeyedSubtree(key: Key('recipe-card-$label'), child: chip(false));
    }
    return Draggable<String>(
      key: Key('recipe-card-$label'),
      data: label,
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(opacity: 0.9, child: chip(true)),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: chip(false)),
      child: GestureDetector(
        onTap: () => setState(() => _selected = chosen ? null : label),
        child: chip(false),
      ),
    );
  }

  /// 做完最后一步：停在做完的台面上看结果，再进结算。
  Widget _buildFinish(Recipe r) {
    return ListView(
      children: [
        const Text(
          '实验做完了，看看台面上的结果：',
          key: Key('recipe-finish-title'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 8),
        RecipeBench(
          key: const Key('recipe-bench'),
          scene: r.benchScene ?? 'heat',
          state: _bench,
        ),
        if (_lastWhy != null) ...[
          const SizedBox(height: 8),
          Text(
            '做对了 ✓ $_lastWhy',
            key: const Key('recipe-last-why'),
            style: const TextStyle(color: LxColors.text),
          ),
        ],
        const SizedBox(height: 12),
        LxButton.subject(
          'chemistry',
          key: const Key('recipe-finish'),
          label: UxLabels.viewResult,
          onPressed: () => setState(() => _done = true),
        ),
      ],
    );
  }

  Widget _buildDone(Recipe r) {
    final points = _recycle ? [for (final s in _steps) s.why] : r.takeaway;
    return ChemSettlement(
      firstTryCorrect: _steps.where((s) => !_missed.contains(s.id)).length,
      total: _steps.length,
      learned: [
        SettlementLearnedItem(
          title: _recycle ? '这些步骤的道理' : '你刚才用到的道理',
          explanation: points.join('\n'),
        ),
      ],
    );
  }
}
