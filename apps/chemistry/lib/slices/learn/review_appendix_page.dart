import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/appendix_review_loader.dart';
import '../report_entry.dart';
import 'review_games.dart';

/// 复习与提高入口（C-IN-46）：把第 1–7 单元「整理与提升」知识结构与附录Ⅰ 仪器做成「练」。
/// 三个小游戏：仪器点名配图、单元配对、单元快速分类；第四页「查阅」保留文字图鉴。
/// 文字均为自写概括，不含教材原文；仪器画是示意画，使用仪器只在老师指导下进行。
class ReviewAppendixPage extends StatefulWidget {
  const ReviewAppendixPage({
    super.key,
    required this.reviews,
    required this.instruments,
  });

  final List<UnitReview> reviews;
  final List<AppendixInstrument> instruments;

  @override
  State<ReviewAppendixPage> createState() => _ReviewAppendixPageState();
}

class _ReviewAppendixPageState extends State<ReviewAppendixPage> {
  int _tab = 0;

  static const _tabs = ['仪器点名', '单元配对', '快速分类', '查阅'];
  static const _tabKeys = ['inst', 'pair', 'sort', 'ref'];

  static const _bold = TextStyle(
    fontWeight: FontWeight.bold,
    color: LxColors.text,
  );
  static const _body = TextStyle(color: LxColors.text);

  @override
  Widget build(BuildContext context) {
    return LessonScaffold(
      subject: 'chemistry',
      title: '复习与提高',
      report: ChemReportButton(targetId: '复习与提高'),
      phase: _tab == 3 ? 0 : 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                      child: GestureDetector(
                        key: Key('review-tab-${_tabKeys[i]}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = i),
                        child: Container(
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == _tab
                                ? LxColors.subjectColor('chemistry')
                                : Colors.white,
                            border: Border.all(
                              color: i == _tab
                                  ? LxColors.subjectColor('chemistry')
                                  : LxColors.tileEdge,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Text(
                            _tabs[i],
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: LxColors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (_tab) {
              0 => InstrumentGame(
                key: const Key('review-game-inst'),
                instruments: widget.instruments,
              ),
              1 => UnitPairGame(
                key: const Key('review-game-pair'),
                reviews: widget.reviews,
              ),
              2 => UnitSortGame(
                key: const Key('review-game-sort'),
                reviews: widget.reviews,
              ),
              _ => _reference(),
            },
          ),
        ],
      ),
    );
  }

  Widget _reference() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final u in widget.reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LxCard(
              key: Key('review-unit-${u.unit}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${u.title}（${u.page}）', style: _bold),
                  for (final n in u.nodes)
                    Text('· ${n.label}：${n.summary}', style: _body),
                ],
              ),
            ),
          ),
        const Text('仪器图鉴', style: _bold),
        for (final i in widget.instruments)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LxCard(
              key: Key('instrument-${i.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i.name}（${i.page}）', style: _bold),
                  Text('用途：${i.use}', style: _body),
                  Text('注意：${i.caution}', style: _body),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
