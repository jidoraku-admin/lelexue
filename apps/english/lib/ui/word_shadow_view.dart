import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/vocab_card.dart';
import '../domain/word_drag_round.dart';
import 'en_tile.dart';
import 'word_icon.dart';

/// 词卡拖拼的拼词区（EN-T-463）：整词亮相 → 打散 → 把字母拖进单词的「影子」，
/// 拼完字母变色、出现词图和一句本单元例句，朗读后自动进入下一个词。
/// 页面只管轮次与结算；这里负责一个词的亮相、拖拽吸附、放错弹回和拼完展示。
/// 判定仍用 [WordDragRound]：放错只记次数、不扣分、不计时；连续放错两次自动替学生摆好第一块。
class WordShadowView extends StatefulWidget {
  const WordShadowView({
    super.key,
    required this.round,
    required this.speech,
    required this.onSolved,
    required this.onAutoNext,
    this.card,
    this.revealDuration = const Duration(milliseconds: 2500),
    this.autoNextDelay = const Duration(milliseconds: 3500),
  });

  final WordDragRound round;
  final SpeechPlayer speech;

  /// 词拼完（引擎已记完成）后通知页面刷新。
  final VoidCallback onSolved;

  /// 拼完展示并朗读之后，自动进入下一个词（最后一个词则进入结算）。
  final VoidCallback onAutoNext;

  /// 本词的讲解卡（图、例句）；没有则只显示通用配图、不显示例句。
  final VocabCard? card;
  final Duration revealDuration;
  final Duration autoNextDelay;

  @override
  State<WordShadowView> createState() => _WordShadowViewState();
}

class _WordShadowViewState extends State<WordShadowView> {
  static const int _maxOneRow = 12;
  static const double _slotH = 56;
  static const double _tileSize = 52;

  late final List<GlobalKey> _slotKeys;
  late List<int?> _slotPart;
  late final List<int> _trayOrder;
  late final int _stage;
  String? _distractor;
  final Set<int> _hintSlots = {};
  late bool _revealing;
  int? _flashSlot;
  String? _message;
  bool _solved = false;
  Timer? _revealTimer;
  Timer? _flashTimer;
  Timer? _speakTimer;
  Timer? _autoTimer;

  WordDragRound get _r => widget.round;
  List<String> get _parts => _r.current.parts;

  @override
  void initState() {
    super.initState();
    final n = _parts.length;
    _slotKeys = List.generate(n, (_) => GlobalKey());
    _slotPart = List<int?>.filled(n, null);
    _stage = _r.stage;
    // 托盘顺序取引擎的打散顺序；打散后若恰好是正确顺序，转一位，保证不是现成答案。
    final order = [for (final id in _r.engine.tray) int.parse(id.substring(1))];
    for (var t = 0; t < n && n > 1 && _isInOrder(order); t++) {
      order.add(order.removeAt(0));
    }
    // 听音阶段多放一个易混的干扰字母（放进托盘的中间，不影响拼对）。
    _distractor = _stage == 2 ? _r.distractor : null;
    if (_distractor != null) order.insert(order.length ~/ 2, n);
    _trayOrder = order;
    _syncFromEngine();
    _solved = _r.wordDone;
    // 只有第一阶段先亮相整词；后两阶段不亮词形。
    _revealing =
        _stage == 0 && widget.revealDuration > Duration.zero && !_solved;
    if (_revealing) {
      _revealTimer = Timer(widget.revealDuration, _endReveal);
    }
    if (_solved) _afterSolved();
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _flashTimer?.cancel();
    _speakTimer?.cancel();
    _autoTimer?.cancel();
    super.dispose();
  }

  String _label(int k) => k < _parts.length ? _parts[k] : (_distractor ?? '');

  bool _isInOrder(List<int> order) {
    var allSame = true;
    for (var i = 0; i < order.length; i++) {
      if (_parts[order[i]] != _parts[i]) return false;
      if (_parts[i] != _parts[0]) allSame = false;
    }
    return !allSame;
  }

  /// 降档时引擎替学生摆好的块，同步到本地摆放。
  void _syncFromEngine() {
    final pl = _r.engine.placements;
    for (var i = 0; i < _slotPart.length; i++) {
      final p = pl['s$i'];
      if (p != null) _slotPart[i] = int.parse(p.substring(1));
    }
  }

  void _endReveal() {
    if (!mounted || !_revealing) return;
    setState(() => _revealing = false);
  }

  Set<int> get _used => _slotPart.whereType<int>().toSet();

  /// 把第 [k] 个字母块放向第 [slot] 格：字母对才吸附，错了弹回（不扣分）。
  void _tryPlace(int slot, int k) {
    if (_solved || _revealing || _slotPart[slot] != null) return;
    if (_label(k) == _parts[slot]) {
      setState(() {
        _slotPart[slot] = k;
        _message = null;
      });
      if (_slotPart.every((p) => p != null)) _complete();
    } else {
      _r.noteResult(false);
      _syncFromEngine();
      setState(() {
        _flashSlot = slot;
        _message = _r.justSimplified
            ? '换个简单点的：第一个字母已经帮你摆好。'
            : '不是这里，字母弹回去了，再试试。';
      });
      _flashTimer?.cancel();
      _flashTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _flashSlot = null);
      });
    }
  }

  /// 点托盘里的块：放进第一个空格，字母不对同样弹回。
  void _tapPart(int k) {
    final slot = _slotPart.indexWhere((p) => p == null);
    if (slot < 0) return;
    _tryPlace(slot, k);
  }

  /// 提示（按需点才出，计一次提示）：在下一个空格里显示一个淡色的目标字母。
  void _hint() {
    if (_solved || _revealing) return;
    final slot = _slotPart.indexWhere((p) => p == null);
    if (slot < 0) return;
    _r.noteHint();
    setState(() {
      _hintSlots.add(slot);
      _message = '提示：这一格要放「${_parts[slot]}」。';
    });
  }

  void _complete() {
    final eng = _r.engine;
    for (var i = 0; i < _slotPart.length; i++) {
      if (!eng.placements.containsKey('s$i')) {
        eng.place('s$i', 'p${_slotPart[i]}');
      }
    }
    _r.noteResult(eng.submit().completed);
    _solved = true;
    widget.onSolved();
    _afterSolved();
  }

  /// 拼完：读单词，稍后读例句，再自动下一个。
  void _afterSolved() {
    final item = _r.current;
    widget.speech.speak(item.audioId);
    final example = widget.card?.example ?? '';
    _speakTimer = Timer(const Duration(milliseconds: 1200), () {
      if (example.isEmpty) return;
      widget.speech.hasAudio(example).then((ok) {
        if (ok && mounted) widget.speech.speak(example);
      });
    });
    _autoTimer = Timer(widget.autoNextDelay, () {
      if (mounted) widget.onAutoNext();
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = _r.current;
    // 矮屏（高度不足 700，如 360×560/640）：配图缩小、提示区变矮，
    // 长词字母牌换到第二行时也在屏幕内，不用往下滑（重玩复验）。
    final short = (MediaQuery.maybeOf(context)?.size.height ?? 800) < 700;
    final pic = short ? 56.0 : 96.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SizedBox(
            key: const ValueKey('word-drag-icon'),
            width: pic,
            height: pic,
            child: _listenOnly
                ? Icon(
                    Icons.hearing,
                    size: pic * 0.75,
                    color: const Color(0xFF1E88E5),
                  )
                : _picture(item, pic),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _listenOnly ? '听一听，拼出这个词' : item.zh,
          key: const ValueKey('word-drag-zh'),
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 20),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              key: const ValueKey('word-drag-listen'),
              onPressed: () => widget.speech.speak(item.audioId),
              icon: const Icon(Icons.volume_up),
              label: const Text('再听一遍'),
            ),
            TextButton.icon(
              key: const ValueKey('word-drag-hint'),
              onPressed: _solved || _revealing ? null : _hint,
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('提示'),
            ),
          ],
        ),
        // 固定高度：亮相、拼词、拼完三个阶段，字槽的位置都不动。
        SizedBox(
          key: const ValueKey('word-drag-build-area'),
          height: 2 * (_slotH + 8),
          child: _revealing ? _reveal(item) : _slots(),
        ),
        SizedBox(height: short ? 8 : 12),
        // 托盘区固定最少两行高，拖走块时不让下面的内容跳。
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: Align(
            alignment: Alignment.topCenter,
            child: _solved
                ? _exampleBox()
                : Wrap(
                    key: const ValueKey('en-drag-tray'),
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: _revealing || _solved
                        ? const []
                        : [
                            for (final k in _trayOrder)
                              if (!_used.contains(k)) _trayPart(k),
                          ],
                  ),
          ),
        ),
        SizedBox(
          height: short ? 36 : 52,
          child: Center(
            child: Text(
              _solved ? '' : (_message ?? ''),
              key: const ValueKey('word-drag-message'),
              textAlign: TextAlign.center,
              style: enTileStyle(fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  /// 拼完后托盘位置显示本单元例句（自写短句，只用本单元词）。
  Widget _exampleBox() => SizedBox(
    key: const ValueKey('word-drag-example'),
    height: 112,
    child: Center(
      child: Text(
        widget.card?.example ?? '',
        textAlign: TextAlign.center,
        style: enTileStyle(fontSize: 20),
      ),
    ),
  );

  /// 听音阶段：拼完之前不给图、不给中文，只靠听。
  bool get _listenOnly => _stage == 2 && !_solved;

  Widget _picture(WordDragItem item, double size) {
    final asset = widget.card?.imageAsset ?? '';
    if (asset.isNotEmpty) {
      return SvgPicture.asset(
        asset,
        bundle: englishBundle,
        width: size,
        height: size,
        errorBuilder: (_, _, _) => wordPicture(item.iconId, size: size),
      );
    }
    return wordPicture(item.iconId, size: size);
  }

  Widget _reveal(WordDragItem item) {
    return GestureDetector(
      key: const ValueKey('word-drag-reveal'),
      onTap: _endReveal,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            item.word,
            style: enTileStyle(fontSize: 56, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _slots() {
    final n = _parts.length;
    return LayoutBuilder(
      builder: (context, c) {
        // 长词不折行：十二个字母以内一行排完，字槽按宽度收窄、字号跟着缩（EN-T-477）。
        final perRow = n <= _maxOneRow ? n : (n + 1) ~/ 2;
        final w = ((c.maxWidth / perRow) - 4).clamp(22.0, 56.0);
        final rows = (n + perRow - 1) ~/ perRow;
        final font = w < 34 ? 18.0 : 22.0;
        return DragTarget<int>(
          key: const ValueKey('word-drag-target'),
          onWillAcceptWithDetails: (_) => !_solved,
          onAcceptWithDetails: _onDrop,
          builder: (context, _, _) => SizedBox.expand(
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < rows; r++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            var i = r * perRow;
                            i < n && i < (r + 1) * perRow;
                            i++
                          )
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: _slot(i, w, font),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 松手处靠近哪个空格就吸附到哪个；离得太远不算。
  void _onDrop(DragTargetDetails<int> d) {
    final point = d.offset + const Offset(_tileSize / 2, _tileSize / 2);
    int? best;
    var bestDist = double.infinity;
    for (var i = 0; i < _slotKeys.length; i++) {
      if (_slotPart[i] != null) continue;
      final box = _slotKeys[i].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final center = box.localToGlobal(box.size.center(Offset.zero));
      final dist = (center - point).distance;
      if (dist < bestDist) {
        bestDist = dist;
        best = i;
      }
    }
    if (best == null || bestDist > 90) return;
    _tryPlace(best, d.data);
  }

  Widget _slot(int i, double w, double font) {
    final placed = _slotPart[i];
    final flash = _flashSlot == i;
    Color bg = const Color(0xFFF3F3F3);
    if (placed != null) bg = const Color(0xFFDFF5E1);
    if (flash) bg = const Color(0xFFFFE3E0);
    return KeyedSubtree(
      key: ValueKey('slot-box-$i'),
      child: Container(
        key: _slotKeys[i],
        width: w,
        height: _slotH,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: placed != null
                ? const Color(0xFF43A047)
                : const Color(0xFFBDBDBD),
          ),
        ),
        child: placed != null
            ? Text(
                _parts[placed],
                key: ValueKey('slot-s$i'),
                style: enTileStyle(
                  fontSize: font,
                  color: _solved
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF1A1A1A),
                  fontWeight: _solved ? FontWeight.bold : null,
                ),
              )
            : (_hintSlots.contains(i)
                  ? Text(
                      // 只有点了「提示」的格子才露出淡色的目标字母。
                      _parts[i],
                      key: ValueKey('shadow-s$i'),
                      style: enTileStyle(
                        fontSize: font,
                        color: const Color(0x55000000),
                      ),
                    )
                  : null),
      ),
    );
  }

  Widget _chip(int k, {bool face = false}) {
    final chip = Material(
      color: const Color(0xFFF3F3F3),
      elevation: face ? 4 : 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: _parts.length > 8 ? 38 : _tileSize,
          minHeight: _tileSize,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _parts.length > 8 ? 8 : 14,
            vertical: 8,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(_label(k), style: enTileStyle(fontSize: 22)),
          ),
        ),
      ),
    );
    if (!face) return chip;
    // 被按住的字母：长出简单的眼睛和嘴（自画）。
    return Stack(
      alignment: Alignment.center,
      children: [
        chip,
        const Positioned.fill(child: CustomPaint(painter: _FacePainter())),
      ],
    );
  }

  Widget _trayPart(int k) {
    final chip = _chip(k);
    return Draggable<int>(
      key: ValueKey('part-p$k'),
      data: k,
      dragAnchorStrategy: (_, _, _) =>
          const Offset(_tileSize / 2, _tileSize / 2),
      onDragStarted: () async {
        // 单个字母名多数没有录音：没有就不读，免得弹「声音没放出来」
        if (await widget.speech.hasAudio(_label(k))) {
          widget.speech.speak(_label(k));
        }
      },
      feedback: SizedBox(
        width: (_parts.length > 8 ? 38 : _tileSize) + 12,
        height: _tileSize,
        child: _chip(k, face: true),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: GestureDetector(onTap: () => _tapPart(k), child: chip),
    );
  }
}

class _FacePainter extends CustomPainter {
  const _FacePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final dark = Paint()..color = const Color(0xFF1A1A1A);
    final eyeY = size.height * 0.2;
    for (final x in [size.width * 0.3, size.width * 0.7]) {
      canvas.drawCircle(Offset(x, eyeY), 5, white);
      canvas.drawCircle(Offset(x, eyeY), 2.5, dark);
    }
    final mouth = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.86),
        width: 16,
        height: 10,
      ),
      0,
      3.14159,
      false,
      mouth,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
