import 'package:lelexue_english/ui/en_tile.dart';

import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/shop_stall_adapter.dart';
import '../domain/shop_stall_round.dart';
import 'en_sentence_build_view.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 摆摊找零（R4）：按顾客的话把货拖到柜台，摆对后读出句型；摆错可无限重摆。
/// 页面只做展示；进度与判定在 [ShopStallRound]。数据在单元数据同目录 shop_stall.json。
class ShopStallPage extends StatefulWidget {
  const ShopStallPage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}shop_stall.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<ShopStallPage> createState() => _ShopStallPageState();
}

class _ShopStallPageState extends State<ShopStallPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(ShopStallPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  ShopStallRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _message;
  bool _finished = false;
  int _firstTry = 0;
  int _listens = 1;

  @override
  void initState() {
    super.initState();
    _seed = widget.seed;
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  void _start(Map<String, dynamic> data) {
    final orders = shopStallOrdersFromJson(
      data,
      ShopStallPage.unitKeyFor(widget.assetPath),
      seed: _seed++,
    );
    _round = orders.isEmpty
        ? null
        : ShopStallRound(orders: orders, seed: _seed);
    _message = null;
    _finished = false;
    _firstTry = 0;
    _listens = 1;
    if (_round != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _round != null) _speech.speak(_round!.current.audioId);
      });
    }
  }

  void _afterSubmit(BuildResult result) {
    final r = _round!;
    final clean = r.wrongInOrder == 0;
    final ok = r.noteResult(result.completed);
    if (ok && clean) _firstTry++;
    setState(() {
      // 摆错一次，字幕就放开（算多听了一遍）：看文字不算错。
      if (!ok) _listens++;
      _message = ok
          ? '顾客满意了！${r.current.sentence}${r.current.total > 0 ? ' 收钱：${r.current.total} 元' : ''}'
          : r.justSimplified
          ? '换个简单点的：用不上的货已经收走了。'
          : '数量或货物不对，再听一遍顾客的话，重新摆一摆。';
    });
    if (ok) _speech.speak(r.current.audioId);
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _message = null;
        _listens = 1;
      }
    });
    if (!_finished) _speech.speak(r.current.audioId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('加载失败：${snap.error}'));
        if (!snap.hasData) return const LxLoadingView();
        if (_data == null) {
          _data = snap.data;
          _start(_data!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可摆的货，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('shop-stall-result'),
            firstTryCorrect: _firstTry,
            total: r.learned.length,
            learned: [
              for (final o in r.learned)
                SettlementLearnedItem(
                  title: o.sentence,
                  explanation: '顾客说：${o.sentence}',
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final order = r.current;
        return LessonScaffold(
          subject: 'english',
          title: '摆摊找零',
          phase: 1,
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'shop_stall'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '听顾客的话，把货拖到柜台格子里',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
              ),
              TextButton.icon(
                key: const ValueKey('shop-stall-listen'),
                onPressed: () {
                  _speech.speak(order.audioId);
                  setState(() => _listens++);
                },
                icon: const Icon(Icons.volume_up),
                label: const Text('再听一遍'),
              ),
              // EN-T-467：共通字幕组件，听满两遍（含开局自动读的一遍）后可看字。
              AudioCaption(
                key: const ValueKey('shop-stall-caption'),
                text: order.sentence,
                playedCount: _listens,
                settings: englishCaptions,
                resetKey: r.index,
              ),
              Text(
                '货架：${order.shelf.map((g) => '${g.label}（${g.zh}）${g.price > 0 ? ' ${g.price}元' : ''}').join('，')}',
                textAlign: TextAlign.center,
              ),
              EnDragScope(
                child: EnSentenceBuildView(
                  key: ValueKey('shop-stall-${r.index}-${r.engine.hashCode}'),
                  engine: r.engine,
                  submitLabel: '检查',
                  undoLabel: '撤回',
                  clearLabel: '清空',
                  onSubmitted: _afterSubmit,
                ),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_message!, textAlign: TextAlign.center),
                ),
              if (r.orderDone)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LxButton.primary(
                    key: const ValueKey('shop-stall-next'),
                    label: r.isFinished ? '看结果' : '下一单',
                    onPressed: _next,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
