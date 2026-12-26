import 'dart:convert';

import '../data/english_assets.dart';
import '../domain/word_art_index.dart' show wordArtAssetFor;
import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/learn_content.dart';
import '../domain/shop_order_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 商店交易（EN-T-392 ⑥）：顾客点单，从货架挑出对应商品放进篮子，点「成交」。
/// 商品取自本单元词汇卡里有专门图标的词；商品不够时显示「敬请期待」并带返回键。
class ShopPage extends StatefulWidget {
  const ShopPage({
    super.key,
    required this.assetPath,
    this.goods,
    this.seed = 0,
  });

  final String assetPath;

  /// 测试可直接传入商品；为空时读本单元讲解卡。
  final List<ShopGood>? goods;
  final int seed;

  /// assets/data/pep/unit1.json → unit1。
  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  ShopOrderRound? _round;
  List<ShopGood> _all = const [];
  bool _loaded = false;
  String? _message;
  int _seed = 0;

  @override
  void initState() {
    super.initState();
    _seed = widget.seed;
    _load();
  }

  Future<void> _load() async {
    var goods = widget.goods;
    if (goods == null) {
      final c = await loadLearnContent(ShopPage.unitKeyFor(widget.assetPath));
      final sellable = await sellableGoods(
        ShopPage.unitKeyFor(widget.assetPath),
      );
      goods = [
        for (final v in c?.vocab ?? const [])
          if ((hasDedicatedIcon(v.en) || wordArtAssetFor(v.en) != null) &&
              sellable.contains(v.en.toLowerCase()))
            ShopGood(v.en, v.zh),
      ];
    }
    if (!mounted) return;
    setState(() {
      _all = goods!;
      _start();
      _loaded = true;
    });
  }

  void _start() {
    final r = ShopOrderRound(_all, seed: _seed++);
    _round = r.orders.isEmpty ? null : r;
    _message = null;
  }

  void _submit() {
    final r = _round!;
    if (r.basket.isEmpty) {
      setState(() => _message = '先从货架上挑商品放进篮子。');
      return;
    }
    final wrong = r.wrongItems;
    final miss = r.missing;
    final ok = r.submit();
    setState(() {
      _message = ok
          ? '成交！'
          : wrong.isNotEmpty
          ? '篮子里的 ${wrong.map((g) => g.en).join('、')} 顾客没要，拿出来再看看。'
          : '还少 ${miss.length} 件，再看看订单。';
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    void close() => Navigator.of(context).maybePop();
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: const LxLoadingView(),
      );
    }
    if (r == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('商店交易'),
          leading: const BackButton(),
          actions: [englishReportButton(gameId: 'shop')],
        ),
        body: const Center(
          key: Key('shop-empty'),
          child: Text('这个单元的商店还在备货，敬请期待'),
        ),
      );
    }
    if (r.finished) {
      return EnglishSettlement(
        key: const Key('shop-result'),
        firstTryCorrect: r.firstTryCorrect,
        total: r.total,
        learned: [
          for (final g in r.learned)
            SettlementLearnedItem(title: g.en, explanation: g.zh),
        ],
        onReplay: () => setState(_start),
        onBack: close,
      );
    }
    final o = r.current;
    return LessonScaffold(
      subject: 'english',
      title: '商店交易',
      phase: 1,
      step: r.index,
      total: r.total,
      onClose: close,
      report: englishReportButton(gameId: 'shop'),
      body: ListView(
        children: [
          Text(
            '顾客点单：${o.wanted.map((g) => '${g.en}（${g.zh}）').join(' + ')}',
            key: const Key('shop-order'),
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
          ),
          const SizedBox(height: 12),
          const Text('货架（点一下放进篮子，再点拿出来）', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in o.shelf)
                _tile(
                  g,
                  picked: r.basket.contains(g),
                  onTap: () => setState(() {
                    r.toggle(g);
                    _message = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '篮子：${r.basket.isEmpty ? '（空）' : r.basket.map((g) => g.en).join('、')}',
            key: const Key('shop-basket'),
            textAlign: TextAlign.center,
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _message!,
                key: const Key('shop-message'),
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 12),
          LxButton.primary(
            key: const Key('shop-submit'),
            label: '成交',
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _tile(
    ShopGood g, {
    required bool picked,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: Key('shop-good-${g.en}'),
      onTap: onTap,
      child: Container(
        width: 88,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(width: picked ? 3 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            wordPicture(g.en, size: 32),
            Text(g.en, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// 本单元店里真能买到的商品（assets/data/pep/shop_goods.json）；没列出的单元为空，不出商店交易。
Future<Set<String>> sellableGoods(String unitKey) async {
  try {
    final j = jsonDecode(
      await englishBundle.loadString('assets/data/pep/shop_goods.json'),
    ) as Map<String, dynamic>;
    final u = (j['units'] as Map?)?[unitKey] as Map?;
    return {
      for (final g in (u?['goods'] as List? ?? const []))
        (g as String).toLowerCase(),
    };
  } catch (_) {
    return const {};
  }
}
