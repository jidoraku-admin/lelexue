// CH-86 要求页 03：词牌搭路的路面。起点词牌 + linkCount 格；已铺的格显示词牌，
// 下一格是拖放目标。格数、已铺词都由调用方（页面从 WordChainSession 读出）传入。

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

class WordRoadBoard extends StatelessWidget {
  const WordRoadBoard({
    super.key,
    required this.start,
    required this.laid,
    required this.cells,
    required this.onDrop,
    this.bounce = false,
  });

  /// 起点词牌上的词。
  final String start;

  /// 已铺上的词（按顺序）。
  final List<String> laid;

  /// 路的总格数（= WordChainRound.linkCount）。
  final int cells;

  /// 把手牌（下标）拖到下一格时回调。
  final void Function(int handIndex) onDrop;

  /// 刚接不上：下一格描粗提示（只提示，不扣分）。
  final bool bounce;

  Widget _tile(String word, {Key? key}) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: LxColors.background,
      border: Border.all(color: LxColors.outline),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      word,
      style: const TextStyle(fontSize: 22, color: LxColors.text),
    ),
  );

  Widget _empty({Key? key, bool hot = false}) => Container(
    key: key,
    width: 72,
    height: 46,
    decoration: BoxDecoration(
      border: Border.all(
        color: hot ? LxColors.text : LxColors.outline,
        width: hot ? 2 : 1,
      ),
      borderRadius: BorderRadius.circular(10),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final kids = <Widget>[_tile(start, key: const ValueKey('road-start'))];
    for (var i = 0; i < cells; i++) {
      kids.add(const Icon(Icons.arrow_forward, color: LxColors.textSecondary));
      if (i < laid.length) {
        kids.add(_tile(laid[i], key: ValueKey('road-cell-$i')));
      } else if (i == laid.length) {
        kids.add(
          DragTarget<int>(
            key: const ValueKey('road-next'),
            onAcceptWithDetails: (d) => onDrop(d.data),
            builder: (context, candidate, _) =>
                _empty(hot: bounce || candidate.isNotEmpty),
          ),
        );
      } else {
        kids.add(_empty(key: ValueKey('road-cell-$i')));
      }
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 8,
      children: kids,
    );
  }
}
