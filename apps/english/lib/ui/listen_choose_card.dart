import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/listening_player.dart';

/// 听选题界面组件（WBS 9.3，英语-37）。
///
/// 只负责展示与交互：播放按钮（受 [ListeningPlayer] 次数限制）、语速选择、选项。
/// 音频播放由 [onPlay] 回调交给上层；判题交给 judgeListenChoose。
class ListenChooseCard extends StatefulWidget {
  const ListenChooseCard({
    super.key,
    required this.player,
    required this.options,
    required this.onPlay,
    required this.onChoose,
    this.isCorrect,
  });

  final ListeningPlayer player;
  final List<String> options;

  /// 一次播放被允许时调用，参数为当前倍速。
  final void Function(double rate) onPlay;
  final void Function(int index) onChoose;

  /// 给出时，选错不锁题，可改选别的答案；不给则选后即锁（旧行为）。
  final bool Function(int index)? isCorrect;

  @override
  State<ListenChooseCard> createState() => _ListenChooseCardState();
}

class _ListenChooseCardState extends State<ListenChooseCard> {
  int? _chosen;

  bool get _locked =>
      _chosen != null &&
      (widget.isCorrect == null || widget.isCorrect!(_chosen!));

  void _play() {
    if (!widget.player.tryPlay()) return;
    widget.onPlay(widget.player.speed.rate);
    setState(() {});
  }

  String _speedLabel(ListeningSpeed s) => switch (s) {
    ListeningSpeed.slow => '慢',
    ListeningSpeed.medium => '中',
    ListeningSpeed.normal => '正常',
  };

  @override
  Widget build(BuildContext context) {
    final p = widget.player;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LxButton.primary(
          key: const Key('lc-play'),
          onPressed: p.canPlay ? _play : null,
          label: '播放（还可听 ${p.remaining} 次）',
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              for (final s in ListeningSpeed.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceTile(
                      key: Key('lc-speed-${s.name}'),
                      subject: 'english',
                      label: _speedLabel(s),
                      state: p.speed == s
                          ? ChoiceState.selected
                          : ChoiceState.normal,
                      onTap: () => setState(() => p.speed = s),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoiceTile(
              key: Key('lc-option-$i'),
              subject: 'english',
              label: widget.options[i],
              state: _chosen == i ? ChoiceState.selected : ChoiceState.normal,
              onTap: _locked || _chosen == i
                  ? null
                  : () {
                      setState(() => _chosen = i);
                      widget.onChoose(i);
                    },
            ),
          ),
      ],
    );
  }
}
