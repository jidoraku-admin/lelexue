import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/basket_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../lab_art/lab_art.dart';
import '../report_entry.dart';

/// 放错时卡片、篮子和文字提示共用的红色。
const Color _wrongColor = Color(0xFFC62828);

/// C-R1 分类篮：把物品卡放进篮子（拖过去，或先点卡再点篮子）。
/// 放错卡片回到待分类并提示判据，不扣分、不计时；放对卡片落入篮子并显示依据。
/// 每张卡首次放置计一次作答（questionId 为物品 id），重放不再计。
/// 专用理由：共通暂无分类篮组件，本页为化学适配层，可上移（见 PR 描述）。
class BasketPage extends StatefulWidget {
  const BasketPage({
    super.key,
    required this.scoring,
    required this.question,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final BasketQuestion question;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  @override
  State<BasketPage> createState() => _BasketPageState();
}

class _BasketPageState extends State<BasketPage> {
  late bool _ready;
  final Map<String, String> _placed = {}; // 已放对：物品 → 篮子
  final Set<String> _scored = {}; // 已计过作答的物品
  final Set<String> _firstTry = {}; // 首次放置就放对的物品
  String? _selected;
  String? _hint;
  String? _lastReason;
  String? _wrongCard; // 刚放错的卡片与篮子：红框，和文字提示同色
  String? _wrongBasket;
  final _wrongRun = WrongRun();

  @override
  void initState() {
    super.initState();
    _ready = widget.question.safety.isEmpty;
  }

  List<BasketItem> get _group =>
      widget.question.items.take(widget.question.groupSize).toList();

  bool get _done => _group.every((i) => _placed.containsKey(i.id));

  void _drop(String itemId, String basketId) {
    final q = widget.question;
    final item = q.items.firstWhere((i) => i.id == itemId);
    final ok = judgeBasket(q, {itemId: basketId}).allCorrect;
    if (_scored.add(itemId)) {
      if (ok) _firstTry.add(itemId);
      widget.scoring.recordAnswer(
        knowledgePointId: q.knowledgePointId,
        level: q.level,
        newContext: q.level == 3,
        correct: ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: itemId,
      );
    }
    setState(() {
      _wrongRun.record(ok);
      _selected = null;
      _wrongCard = ok ? null : itemId;
      _wrongBasket = ok ? null : basketId;
      if (ok) {
        _placed[itemId] = basketId;
        _hint = null;
        _lastReason = '${item.label}：${item.reason}';
      } else {
        final b = q.baskets.where((b) => b.id == basketId).firstOrNull;
        _hint = b == null
            ? q.retryHint
            : '「${item.label}」不属于「${b.label}」（${b.hint}）。${q.retryHint}';
        _lastReason = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    if (!_ready) {
      return LessonScaffold(
        subject: 'chemistry',
        title: q.title,
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '安全提示：${q.safety}',
                style: const TextStyle(color: LxColors.text),
              ),
              const SizedBox(height: 16),
              LxButton.primary(
                onPressed: () => setState(() => _ready = true),
                label: '我读完了',
              ),
            ],
          ),
        ),
      );
    }
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: q.title,
        report: ChemReportButton(targetId: q.title, questionId: q.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry.length,
          total: _group.length,
          learned: [
            SettlementLearnedItem(title: '这一组分类', explanation: q.explain),
            for (final i in _group)
              SettlementLearnedItem(title: i.label, explanation: i.reason),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: q.title,
      report: ChemReportButton(targetId: q.title, questionId: q.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '把每张卡拖进篮子，或先点卡再点篮子。',
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            // 篮子位置固定在上方；待分类卡区预留最小高度，放走卡片不再让篮子上跳。
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final b in q.baskets) Expanded(child: _basket(b)),
              ],
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              key: const Key('basket-tray'),
              constraints: const BoxConstraints(minHeight: 120),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                // 每张卡有固定槽位：放走一张后其余卡片不重排，避免拖错。
                children: [
                  for (final i in _group)
                    SizedBox(
                      key: Key('basket-slot-${i.id}'),
                      width: _narrow(context) ? 140 : 150,
                      height: _narrow(context) ? 100 : 130,
                      child: _placed.containsKey(i.id)
                          ? null
                          : Center(child: _card(i)),
                    ),
                ],
              ),
            ),
            if (_hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _hint!,
                  key: const Key('basket-hint'),
                  style: const TextStyle(color: _wrongColor),
                ),
              ),
            BackToLearnPrompt(run: _wrongRun, onTap: widget.onBackToLearn),
            if (_lastReason != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _lastReason!,
                  key: const Key('basket-reason'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              '仅作教材实验示意，不在家操作',
              style: TextStyle(color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }

  /// 物品的仪器示意图：illustration 写成「lab:仪器名」（LabInstrument 的枚举名）时画出外形，否则不画。
  Widget? _art(BasketItem i, double size) {
    const prefix = 'lab:';
    if (!i.illustration.startsWith(prefix)) return null;
    final name = i.illustration.substring(prefix.length);
    final kind = LabInstrument.values.where((k) => k.name == name).firstOrNull;
    if (kind == null) return null;
    return Semantics(
      label: '${i.label}的示意图',
      child: InstrumentArt(kind, size: size),
    );
  }

  /// 手机窄屏：卡片缩小成一行放两张，篮子和卡片同屏，手指才拖得到。
  bool _narrow(BuildContext context) => MediaQuery.sizeOf(context).width < 480;

  Widget _card(BasketItem i) {
    final selected = _selected == i.id;
    final wrong = _wrongCard == i.id;
    final chip = Material(
      color: selected ? LxColors.brandAccent : LxColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: wrong
            ? const BorderSide(color: _wrongColor, width: 3)
            : BorderSide.none,
      ),
      child: InkWell(
        key: Key('basket-card-${i.id}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _selected = selected ? null : i.id),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: 48,
            maxWidth: _narrow(context) ? 140 : 150,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?_art(i, _narrow(context) ? 56 : 72),
                Text(
                  i.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: LxColors.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Draggable<String>(
      data: i.id,
      feedback: Material(color: Colors.transparent, child: chip),
      childWhenDragging: Opacity(opacity: 0.4, child: chip),
      child: chip,
    );
  }

  Widget _basket(Basket b) {
    final inside = [
      for (final i in _group)
        if (_placed[i.id] == b.id) i,
    ];
    return DragTarget<String>(
      onAcceptWithDetails: (d) => _drop(d.data, b.id),
      builder: (context, candidates, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          key: Key('basket-${b.id}'),
          onTap: _selected == null ? null : () => _drop(_selected!, b.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(
                color: _wrongBasket == b.id
                    ? _wrongColor
                    : candidates.isNotEmpty
                    ? LxColors.brandAccent
                    : LxColors.textSecondary,
                width: _wrongBasket == b.id ? 3 : 1,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.label,
                  style: const TextStyle(
                    color: LxColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  b.hint,
                  style: const TextStyle(color: LxColors.textSecondary),
                ),
                for (final i in inside)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      key: Key('basket-in-${i.id}'),
                      children: [
                        // 手机窄屏：放进篮子的物品只留一行字，篮子不再越放越高，
                        // 否则篮子被推出屏幕，下一张卡拖不到。
                        if (!_narrow(context)) ?_art(i, 28),
                        Expanded(
                          child: Text(
                            '✓ ${i.label}',
                            maxLines: _narrow(context) ? 1 : null,
                            overflow: _narrow(context)
                                ? TextOverflow.ellipsis
                                : null,
                            style: const TextStyle(color: LxColors.text),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
