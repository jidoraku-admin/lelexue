import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import '../domain/choose_question.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/shop_round.dart';
import 'choose_card.dart';

/// 商店交易页面（WBS 8.4，英语-27）：把 ShopRound 接到选择题库与 ChooseCard。
/// 每笔交易一道语境选词题，选对成交，用完次数交易告吹；成交数达标则买卖成功。
class ShopPage extends StatefulWidget {
  const ShopPage({super.key, required this.assetPath, this.bankSource});

  final String assetPath;

  /// 测试可直接传入题库原文；为空时按 assetPath 读取。
  final String? bankSource;

  /// unit1.json → question_bank/unit1_choose.json。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_choose.json';
  }

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  ShopRound? _round;
  bool _loaded = false;
  JudgeVerdict? _verdict;
  int _cardSeed = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var bank = <ChooseQuestion>[];
    try {
      final src =
          widget.bankSource ??
          await englishBundle.loadString(
            ShopPage.bankPathFor(widget.assetPath),
          );
      bank = parseChooseBank(src);
    } catch (_) {
      // 该单元没有选择题库：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _round = ShopRound(bank);
      _loaded = true;
    });
  }

  void _choose(int index) {
    final v = _round!.submit(index);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
      _verdict = v;
      _cardSeed++; // 换新卡片，选项重新可选。
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('商店交易'),
        actions: [englishReportButton(gameId: 'shop')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.questions.isEmpty
          ? const Center(key: Key('shop-empty'), child: Text('这个单元暂时没有商店交易'))
          : r.finished
          ? _result(r)
          : _deal(r),
    );
  }

  Widget _deal(ShopRound r) {
    final q = r.currentQuestion!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '第 ${r.currentIndex + 1} / ${r.questions.length} 笔交易',
          key: const Key('shop-progress'),
        ),
        Row(
          children: [
            for (final s in r.states)
              Icon(
                s == ShopDealState.done
                    ? Icons.check_circle
                    : s == ShopDealState.failed
                    ? Icons.cancel
                    : Icons.storefront,
              ),
          ],
        ),
        if (_verdict == JudgeVerdict.wrong)
          Text('再试一次：${q.explanation}', key: const Key('shop-retry')),
        ChooseCard(
          key: ValueKey('${q.id}-$_cardSeed'),
          stemText: q.stem,
          options: q.options,
          onChoose: _choose,
        ),
      ],
    );
  }

  Widget _result(ShopRound r) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          r.succeeded ? Icons.shopping_bag : Icons.remove_shopping_cart,
          size: 64,
        ),
        Text(
          r.succeeded
              ? '买卖成功！成交 ${r.doneCount} / ${r.questions.length} 笔'
              : '买卖没谈成：成交 ${r.doneCount} / ${r.questions.length}，需要 ${r.dealsNeeded}',
          key: const Key('shop-result'),
        ),
      ],
    ),
  );
}
