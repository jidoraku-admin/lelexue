import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'en_tile.dart';

/// 看图拼词（EN-T-566）：认词关、Boss、复习关里的看图题，一部分换成动手拼写——
/// 看图，把字母牌一个个点进空格拼出这个词；点错的牌会抖一下并记一次错，拼完算答对。
/// 字母牌 = 词里的字母加两张干扰字母，打乱顺序（按词确定，同一词每次顺序相同）。
bool canSpell(String word) => RegExp(r'^[A-Za-z]{3,7}$').hasMatch(word.trim());

class SpellPad extends StatefulWidget {
  const SpellPad({
    super.key,
    required this.word,
    required this.onWrong,
    required this.onDone,
    this.enabled = true,
  });

  final String word;

  /// 点错一张牌。
  final VoidCallback onWrong;

  /// 全部拼对。
  final VoidCallback onDone;
  final bool enabled;

  @override
  State<SpellPad> createState() => _SpellPadState();
}

class _SpellPadState extends State<SpellPad> {
  late List<String> _tiles;
  late List<bool> _used;
  int _pos = 0;
  int? _shake;

  String get _w => widget.word.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(SpellPad old) {
    super.didUpdateWidget(old);
    if (old.word != widget.word) _build();
  }

  void _build() {
    final rnd = Random(_w.codeUnits.fold<int>(7, (a, c) => a * 31 + c));
    final extra = <String>[];
    const pool = 'abcdefghijklmnopqrstuvwxyz';
    while (extra.length < 2) {
      final c = pool[rnd.nextInt(pool.length)];
      if (!_w.contains(c) && !extra.contains(c)) extra.add(c);
    }
    _tiles = [..._w.split(''), ...extra]..shuffle(rnd);
    _used = List.filled(_tiles.length, false);
    _pos = 0;
    _shake = null;
  }

  void _tap(int i) {
    if (!widget.enabled || _used[i] || _pos >= _w.length) return;
    if (_tiles[i] == _w[_pos]) {
      setState(() {
        _used[i] = true;
        _pos++;
        _shake = null;
      });
      if (_pos == _w.length) widget.onDone();
    } else {
      setState(() => _shake = i);
      widget.onWrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('spell-pad'),
      children: [
        const Text('看图，把字母一个个点进空格，拼出这个词', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: [
            for (var k = 0; k < _w.length; k++)
              Container(
                key: ValueKey('spell-slot-$k'),
                width: 40,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 3,
                      color: k < _pos ? Colors.green : const Color(0xFF9E9E9E),
                    ),
                  ),
                ),
                child: Text(
                  k < _pos ? _w[k] : '',
                  style: enTileStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _tiles.length; i++)
              AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: _used[i] ? 0.25 : 1,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 150),
                  scale: _shake == i ? 0.86 : 1,
                  child: EnTile(
                    key: ValueKey('spell-tile-$i'),
                    label: _tiles[i],
                    fontSize: 24,
                    onTap: widget.enabled && !_used[i] ? () => _tap(i) : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
