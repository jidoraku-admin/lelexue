import 'package:material_ui/material_ui.dart';

import '../core/subject_code.dart';
import '../growth/learned_overview.dart';
import 'lx_ui.dart';
import 'ui_kit.dart';

const _subjectNames = {
  SubjectCode.english: '英语',
  SubjectCode.math: '数学',
  SubjectCode.chinese: '语文',
  SubjectCode.physics: '物理',
  SubjectCode.chemistry: '化学',
};

/// 成长页「学会了／待加强」一页（S-75-a，0094）：孩子和家长共用，只接收数据。
/// 每科一张卡：学会了 N 个、再玩一次更牢 M 个；点某一项通过 [onOpen] 直达那一课。
/// 不排名、不画雷达、不显示个人信息。
class LearnedOverviewCard extends StatelessWidget {
  const LearnedOverviewCard({super.key, required this.subjects, this.onOpen});

  final List<SubjectLearned> subjects;

  /// 为空时只读（家长视图）：知识点只显示，不跳转。
  final void Function(SubjectCode subject, ReplayItem item)? onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in subjects)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SubjectTile(
              data: s,
              onOpen: onOpen == null ? null : (i) => onOpen!(s.subject, i),
            ),
          ),
      ],
    );
  }
}

class _SubjectTile extends StatefulWidget {
  const _SubjectTile({required this.data, required this.onOpen});
  final SubjectLearned data;
  final void Function(ReplayItem)? onOpen;

  @override
  State<_SubjectTile> createState() => _SubjectTileState();
}

class _SubjectTileState extends State<_SubjectTile> {
  static const _collapsed = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final key = d.subject.wireName;
    final color = LxColors.subjectTextColor(key);
    final items = _all ? d.replay : d.replay.take(_collapsed).toList();
    return Container(
      key: Key('learned-$key'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(UiTokens.cardRadius),
        border: Border.all(color: LxColors.tileEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _subjectNames[d.subject]!,
            style: TextStyle(
              fontSize: UiTokens.bodyFont + 2,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          if (d.isEmpty)
            const Text(
              '玩几课就会出现在这里',
              style: TextStyle(
                fontSize: UiTokens.bodyFont,
                color: LxColors.textSecondary,
              ),
            )
          else ...[
            Text(
              '学会了 ${d.learnedCount} 个',
              style: const TextStyle(
                fontSize: UiTokens.bodyFont,
                color: LxColors.text,
              ),
            ),
            if (d.allLearned)
              const Text(
                '全都学会啦，真棒！',
                style: TextStyle(
                  fontSize: UiTokens.bodyFont,
                  color: LxColors.correct,
                ),
              )
            else
              Text(
                '再玩一次更牢 ${d.replayCount} 个',
                style: TextStyle(fontSize: UiTokens.bodyFont, color: color),
              ),
          ],
          for (final item in items)
            if (widget.onOpen == null)
              Padding(
                key: Key('replay-${item.id}'),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  item.title,
                  style: TextStyle(fontSize: UiTokens.bodyFont, color: color),
                ),
              )
            else
              TextButton(
                key: Key('replay-${item.id}'),
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size(UiTokens.minTouch, UiTokens.minTouch),
                ),
                onPressed: () => widget.onOpen!(item),
                child: Text(
                  '${item.title} ›',
                  style: TextStyle(fontSize: UiTokens.bodyFont, color: color),
                ),
              ),
          if (d.replay.length > _collapsed)
            TextButton(
              key: Key('toggle-$key'),
              style: TextButton.styleFrom(
                minimumSize: const Size(UiTokens.minTouch, UiTokens.minTouch),
              ),
              onPressed: () => setState(() => _all = !_all),
              child: Text(
                _all ? '收起' : '看全部 ${d.replayCount} 个',
                style: const TextStyle(fontSize: UiTokens.bodyFont),
              ),
            ),
        ],
      ),
    );
  }
}
