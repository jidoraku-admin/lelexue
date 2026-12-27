import '../feedback_entry.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'english_settlement.dart';
import 'lx_loading_view.dart';
import '../data/unit_repository.dart';
import '../domain/cover_word_round.dart';
import '../domain/unit.dart';

/// 遮词自测（EN-T-604）：看词、遮住一面、从 3 个里选回来。
/// 选对翻开词牌并计分，选错给一句提示可再选，一局 6 个词，最后有结算。
/// 可选遮住中文（看英文选意思）或遮住英文（看中文选单词）。
class CoverWordPage extends StatefulWidget {
  const CoverWordPage({super.key, required this.assetPath});

  final String assetPath;

  @override
  State<CoverWordPage> createState() => _CoverWordPageState();
}

class _CoverWordPageState extends State<CoverWordPage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );

  /// true：遮住中文（看英文想意思）；false：遮住英文（看中文想单词）。
  bool _coverZh = true;
  int _seed = 0;
  CoverWordRound? _round;
  List<Word> _words = const [];
  String? _message;

  void _start() {
    _round = CoverWordRound(_words, coverZh: _coverZh, seed: _seed++);
    _message = null;
  }

  void _switchSide(bool coverZh) {
    setState(() {
      _coverZh = coverZh;
      _start();
    });
  }

  void _choose(CoverWordRound r, int i) {
    final ok = r.pick(i);
    setState(() {
      _message = ok
          ? '对了！翻开词牌看看。'
          : r.revealed
          ? '这个先记下：答案是「${r.answer}」。'
          : '不对，${r.hint}';
    });
  }

  void _next(CoverWordRound r) {
    setState(() {
      r.next();
      _message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('遮词自测'),
        actions: [englishReportButton(gameId: 'cover_word')],
      ),
      body: FutureBuilder<Unit>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const LxLoadingView();
          }
          if (_round == null) {
            _words = snapshot.data!.words;
            _start();
          }
          final r = _round!;
          if (r.total > 0 && r.finished) return _result(r);
          return Column(
            children: [
              _sideToggle(),
              if (r.total == 0)
                const Expanded(
                  child: Center(
                    child: Text('这个单元还没有词表。', key: Key('cover-empty')),
                  ),
                )
              else
                Expanded(child: _card(r)),
            ],
          );
        },
      ),
    );
  }

  Widget _sideToggle() => Padding(
    padding: const EdgeInsets.all(12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        (_coverZh ? LxButton.primary : LxButton.secondary)(
          key: const Key('cover-zh'),
          label: '遮中文',
          expand: false,
          onPressed: () => _switchSide(true),
        ),
        const SizedBox(width: 12),
        (!_coverZh ? LxButton.primary : LxButton.secondary)(
          key: const Key('cover-en'),
          label: '遮英文',
          expand: false,
          onPressed: () => _switchSide(false),
        ),
      ],
    ),
  );

  Widget _card(CoverWordRound r) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${r.index + 1} / ${r.total} 个',
            key: const Key('cover-progress'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          LxCard(
            key: const Key('cover-card'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
              child: Column(
                children: [
                  Text(
                    r.shown,
                    key: const Key('cover-shown'),
                    style: t.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.revealed
                        ? (_coverZh ? r.current.zh : r.current.en)
                        : '？？？',
                    key: const Key('cover-hidden'),
                    style: t.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _coverZh ? '这个词是什么意思？选一个。' : '这是哪个单词？选一个。',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < r.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child:
                  (r.revealed && r.options[i] == r.answer
                  ? LxButton.primary
                  : LxButton.secondary)(
                    key: Key('cover-opt-$i'),
                    label: r.options[i],
                    onPressed: r.revealed ? null : () => _choose(r, i),
                  ),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _message!,
                key: const Key('cover-message'),
                textAlign: TextAlign.center,
              ),
            ),
          if (r.revealed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LxButton.primary(
                key: const Key('cover-next'),
                label: r.index + 1 >= r.total ? '看结果' : '下一个',
                onPressed: () => _next(r),
              ),
            ),
        ],
      ),
    );
  }

  Widget _result(CoverWordRound r) => EnglishSettlement(
    key: const Key('cover-result'),
    firstTryCorrect: r.firstTry,
    total: r.total,
    learned: [
      for (final i in r.items)
        SettlementLearnedItem(
          title: i.word.en,
          explanation: '${i.word.en} 的意思是「${i.word.zh}」。',
        ),
    ],
    onReplay: () => setState(_start),
    onBack: () => Navigator.of(context).maybePop(),
  );
}
