import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../lab_art/lab_art.dart';

/// 水通电的操作玩法：点水分子把它拆成原子，把原子重新拼成氢分子、氧分子（气泡），
/// 再把气泡送进与负极、正极相连的两根管里。每进一个分子，管里的液面就降一格。
/// 全部水分子拆完、原子都拼成分子、气泡都送进管里，就算完成。
///
/// 不在文字里写比例：两根管最后各有几格气体，由学生自己拆、拼、送出来，自己数。
/// 「第一次就做对」= 整个过程没有把气泡送错管。
class ElectrolysisPlay extends StatefulWidget {
  const ElectrolysisPlay({super.key, required this.onSolved, this.waters = 4});

  /// 完成时回调：是否全程没送错管、送对了几次、送错了几次。
  final void Function(bool noMistake, int okSends, int mistakes) onSolved;

  /// 水分子个数（偶数，保证原子能拼成整数个分子）。
  final int waters;

  @override
  State<ElectrolysisPlay> createState() => _ElectrolysisPlayState();
}

enum _Gas { h2, o2 }

class _ElectrolysisPlayState extends State<ElectrolysisPlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  _Gas? _riseTube;
  int _riseCount = 0;

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  late final List<bool> _split = List.filled(widget.waters, false);
  int _h = 0;
  int _o = 0;
  final List<_Gas> _bubbles = [];
  _Gas? _selected; // 选中的一类气泡（同种气泡一起送）
  int _okSends = 0;
  int _neg = 0; // 负极管里的氢分子数
  int _pos = 0; // 正极管里的氧分子数
  int _mistakes = 0;
  String? _msg;
  bool _warn = false;
  bool _fired = false;

  int get _waterLeft => _split.where((s) => !s).length;

  void _say(String m, {bool warn = false}) {
    _msg = m;
    _warn = warn;
  }

  void _splitWater(int i) {
    if (_split[i]) return;
    setState(() {
      _split[i] = true;
      _h += 2;
      _o += 1;
      _say('水分子拆开了：1 个氧原子、2 个氢原子，到原子堆里来了。');
    });
  }

  void _splitAll() {
    if (_waterLeft == 0) return;
    setState(() {
      final n = _waterLeft;
      for (var i = 0; i < _split.length; i++) {
        _split[i] = true;
      }
      _h += 2 * n;
      _o += n;
      _say('$n 个水分子都拆开了：$n 个氧原子、${2 * n} 个氢原子。');
    });
  }

  void _makeH2() {
    setState(() {
      if (_h >= 2) {
        final n = _h ~/ 2;
        _h -= 2 * n;
        for (var k = 0; k < n; k++) {
          _bubbles.add(_Gas.h2);
        }
        _say(
          '${2 * n} 个氢原子两两拼成 $n 个氢分子，变成 $n 个气泡。'
          '${_h == 1 ? '还剩 1 个氢原子，等再拆一个水分子。' : ''}',
        );
      } else if (_h == 1) {
        _say('只剩 1 个氢原子，一个氢分子要 2 个氢原子，再去拆一个水分子。');
      } else {
        _say('还没有氢原子，先点上面的水分子把它拆开。');
      }
    });
  }

  void _makeO2() {
    setState(() {
      if (_o >= 2) {
        final n = _o ~/ 2;
        _o -= 2 * n;
        for (var k = 0; k < n; k++) {
          _bubbles.add(_Gas.o2);
        }
        _say(
          '${2 * n} 个氧原子两两拼成 $n 个氧分子，变成 $n 个气泡。'
          '${_o == 1 ? '还剩 1 个氧原子，等再拆一个水分子。' : ''}',
        );
      } else if (_o == 1) {
        _say('只剩 1 个氧原子，一个氧分子要 2 个氧原子，再去拆一个水分子。');
      } else {
        _say('还没有氧原子，先点上面的水分子把它拆开。');
      }
    });
  }

  void _pick(int i) => setState(() {
    final g = _bubbles[i];
    _selected = _selected == g ? null : g;
    if (_selected != null) _say('同种气泡一起选中了，再点要送进的管子。');
  });

  void _send(_Gas tube) {
    final g = _selected;
    if (g == null) {
      setState(() => _say('先点一个气泡，再点要送进的管子。'));
      return;
    }
    if (g != tube) {
      setState(() {
        _mistakes++;
        _say(
          '放错管了，气泡退回来了。想一想：负极管里的气体比正极管里的多，'
          '数一数你拼出的氢分子和氧分子，哪种更多？',
          warn: true,
        );
        _selected = null;
      });
      return;
    }
    final n = _bubbles.where((b) => b == g).length;
    setState(() {
      _bubbles.removeWhere((b) => b == g);
      _selected = null;
      _okSends++;
      if (g == _Gas.h2) {
        _neg += n;
      } else {
        _pos += n;
      }
      _riseTube = g;
      _riseCount = n;
      _say('$n 个气泡升进管里，管里的水面降了 $n 格。');
    });
    _rise.forward(from: 0);
    if (!_fired && _waterLeft == 0 && _h == 0 && _o == 0 && _bubbles.isEmpty) {
      _fired = true;
      widget.onSolved(_mistakes == 0, _okSends, _mistakes);
    }
  }

  String get _status {
    final parts = <String>[];
    if (_waterLeft > 0) parts.add('水分子 $_waterLeft 个没拆');
    if (_h > 0) parts.add('氢原子 $_h 个');
    if (_o > 0) parts.add('氧原子 $_o 个');
    if (_bubbles.isNotEmpty) parts.add('气泡 ${_bubbles.length} 个等着送进管里');
    return parts.isEmpty ? '全部送完了。' : '还剩：${parts.join('，')}。';
  }

  Widget _atom(Color c, String t) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    child: Text(t, style: const TextStyle(fontSize: 12, color: Colors.white)),
  );

  Widget _risingBubble(int k, _Gas gas) {
    // 每个气泡错开一点出发，从管底升到水面附近，到顶就消失。
    final v = ((_rise.value * 1.5) - k * 0.15).clamp(0.0, 1.0);
    if (v <= 0 || v >= 1) return const SizedBox.shrink();
    return Positioned(
      left: 26.0 + (k.isEven ? 4 : -4) * math.sin(v * 9),
      bottom: 14 + v * 100,
      child: Opacity(
        opacity: 1 - v * v,
        child: Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.8),
            border: Border.all(color: labInk, width: 1.5),
          ),
          child: Text(
            gas == _Gas.h2 ? 'H₂' : 'O₂',
            style: const TextStyle(fontSize: 8, color: labInk),
          ),
        ),
      ),
    );
  }

  Widget _tube(String key, String label, int n, _Gas gas) {
    return Expanded(
      child: InkWell(
        key: Key(key),
        onTap: () => _send(gas),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: LxColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 70,
              height: 150,
              child: Stack(
                children: [
                  CustomPaint(
                    size: const Size(70, 150),
                    painter: _TubePainter(n, widget.waters * 3 ~/ 2),
                  ),
                  if (_riseTube == gas)
                    AnimatedBuilder(
                      animation: _rise,
                      builder: (_, _) => Stack(
                        key: Key('$key-rising'),
                        children: [
                          for (var k = 0; k < math.min(_riseCount, 4); k++)
                            _risingBubble(k, gas),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '气体 $n 格',
              key: Key('$key-count'),
              style: const TextStyle(color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '水通电会分解。先点水分子把它拆开，再把原子拼成气体分子（气泡），'
          '最后点气泡（同种气泡会一起选中）、再点管子，把气体送进去。',
          style: TextStyle(fontSize: 16, color: LxColors.text),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < _split.length; i++)
              InkWell(
                key: Key('electro-water-$i'),
                onTap: () => _splitWater(i),
                child: Container(
                  width: 74,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _split[i] ? LxColors.starOff : labWater,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _split[i] ? '已拆开' : '水分子',
                    style: const TextStyle(color: LxColors.text),
                  ),
                ),
              ),
            TextButton(
              key: const Key('electro-split-all'),
              onPressed: _waterLeft == 0 ? null : _splitAll,
              child: const Text('一次全拆开'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('氢原子：', style: TextStyle(color: LxColors.text)),
            for (var i = 0; i < _h; i++) _atom(const Color(0xFF4A90D9), 'H'),
            Text('（$_h）', style: const TextStyle(color: LxColors.text)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Text('氧原子：', style: TextStyle(color: LxColors.text)),
            for (var i = 0; i < _o; i++) _atom(const Color(0xFFD64545), 'O'),
            Text('（$_o）', style: const TextStyle(color: LxColors.text)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: LxButton.secondary(
                key: const Key('electro-make-h2'),
                onPressed: _makeH2,
                label: '拼氢分子（2 个氢原子）',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LxButton.secondary(
                key: const Key('electro-make-o2'),
                onPressed: _makeO2,
                label: '拼氧分子（2 个氧原子）',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _bubbles.length; i++)
              InkWell(
                key: Key('electro-bubble-$i'),
                onTap: () => _pick(i),
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _selected == _bubbles[i]
                        ? LxColors.brandAccent
                        : labGlass.withValues(alpha: 0.5),
                    border: Border.all(color: labInk, width: 2),
                  ),
                  child: Text(
                    _bubbles[i] == _Gas.h2 ? 'H₂' : 'O₂',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: LxColors.text,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tube('electro-tube-neg', '连负极（－）', _neg, _Gas.h2),
            _tube('electro-tube-pos', '连正极（＋）', _pos, _Gas.o2),
          ],
        ),
        const SizedBox(height: 8),
        if (_msg != null)
          Text(
            _msg!,
            key: const Key('electro-msg'),
            style: TextStyle(
              color: _warn ? const Color(0xFFC62828) : LxColors.text,
            ),
          ),
        Text(
          _status,
          key: const Key('electro-status'),
          style: const TextStyle(color: LxColors.textSecondary),
        ),
      ],
    );
  }
}

/// 一根竖着的玻璃管：下面是水，上面是气体；气体每多一格，水面降一格。
class _TubePainter extends CustomPainter {
  _TubePainter(this.cells, this.capacity);
  final int cells;
  final int capacity;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(14, 4, size.width - 28, size.height - 8);
    final rad = r.width / 2;
    final body = Path()
      ..moveTo(r.left, r.top)
      ..lineTo(r.left, r.bottom - rad)
      ..arcTo(
        Rect.fromLTWH(r.left, r.bottom - 2 * rad, 2 * rad, 2 * rad),
        math.pi,
        -math.pi,
        false,
      )
      ..lineTo(r.right, r.top);
    canvas.drawPath(body, Paint()..color = labGlass);
    final cap = capacity <= 0 ? 1 : capacity;
    final gasH = r.height * (cells / cap).clamp(0.0, 1.0) * 0.9;
    canvas.save();
    canvas.clipPath(body);
    final top = r.top + gasH;
    canvas.drawRect(
      Rect.fromLTRB(r.left, top, r.right, r.bottom),
      Paint()..color = labWater.withValues(alpha: 0.85),
    );
    canvas.restore();
    // 每一格气体画一个小气泡，数得出来。
    final cell = r.height * 0.9 / cap;
    for (var i = 0; i < cells; i++) {
      canvas.drawCircle(
        Offset(r.center.dx, r.top + cell * (i + 0.5)),
        math.min(cell * 0.3, rad * 0.6),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawPath(
      body,
      Paint()
        ..color = labInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TubePainter o) =>
      o.cells != cells || o.capacity != capacity;
}
