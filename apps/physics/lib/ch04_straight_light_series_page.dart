// 第四章「光的直线传播」观测关整关流程（PH-402）：5 道情境依次预测、调节、对照。
import 'dart:convert';

import 'core/common_texts.dart';
import 'core/catalog.dart';
import 'core/physics_assets.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared/feedback/feedback.dart' show FeedbackTargetKind;

import 'feedback_entry.dart';

import 'ch04_straight_light_observation.dart';
import 'ch04_straight_light_observation_page.dart';
import 'hub_texts.dart';
import 'physics_settlement.dart';

class Ch04StraightLightSeriesPage extends StatefulWidget {
  const Ch04StraightLightSeriesPage({super.key, this.source, this.loader});

  /// 测试可直接注入 JSON 文本；为空则读取资源文件。
  final String? source;

  /// 测试可注入读取函数（用于模拟读取失败）；为空则读取资源文件。
  final Future<String> Function()? loader;

  @override
  State<Ch04StraightLightSeriesPage> createState() =>
      _Ch04StraightLightSeriesPageState();
}

class _Ch04StraightLightSeriesPageState
    extends State<Ch04StraightLightSeriesPage> {
  static String get _ttlName => PhysicsCatalog.current.unit(4).lessons[0].title;
  List<LightScenario>? _scenarios;
  Map<String, dynamic> _ui = const {};
  Object? _error;
  int _round = 0;
  int _correct = 0;
  final List<bool> _results = [];
  bool _roundDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.source != null) {
      _apply(widget.source!);
    } else {
      (widget.loader?.call() ??
              loadPhysicsString(
                physicsData('ch04-straight-light-observation.json'),
              ))
          .then((s) {
            if (!mounted) return;
            try {
              setState(() => _apply(s));
            } catch (e) {
              setState(() => _error = e);
            }
          })
          .catchError((Object e) {
            if (mounted) setState(() => _error = e);
          });
    }
  }

  void _apply(String source) {
    final ui = (jsonDecode(source) as Map<String, dynamic>)['ui'];
    if (ui is! Map<String, dynamic>) {
      throw const FormatException('ch04-straight-light-observation：缺少 ui 块');
    }
    _scenarios = parseLightScenarios(source);
    _ui = ui;
  }

  /// 数据读不到时无法取 ui 文案，使用这条兜底提示。

  /// 页面固定文案来自关卡数据（PH-IN-24）。
  String _t(String key) => _ui[key] as String;

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return LessonScaffold(
        subject: 'physics',
        title: _ttlName,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_straight_light_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: Center(
          child: (_ui['loadFailed'] as String?) != null
              ? Text(_ui['loadFailed'] as String)
              : const LevelLoadFailedText(),
        ),
      );
    }
    final list = _scenarios;
    if (list == null) {
      return LessonScaffold(
        subject: 'physics',
        title: _ttlName,
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_straight_light_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_round >= list.length) {
      final stars = lightStars(_correct, list.length);
      return LessonScaffold(
        subject: 'physics',
        title: '$_ttlName$hubTitleJoiner${_t('settleTitle')}',
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        report: physicsReportButton(
          targetId: 'ch04_straight_light_series',
          kind: FeedbackTargetKind.game,
          unit: 'u4',
        ),
        body: PhysicsSettlement(
          key: const Key('light-series-result'),
          results: _results,
          summaryLine: _t('resultTemplate')
              .replaceAll('{correct}', '$_correct')
              .replaceAll('{total}', '${list.length}')
              .replaceAll('{stars}', '$stars'),
          learned: [
            for (final sc in list)
              SettlementLearnedItem(
                title: sc.name,
                explanation: (sc.spotAppears
                    ? _t('factAppears')
                    : _t('factNone')),
              ),
          ],
          onNext: () => Navigator.of(context).maybePop(),
          onBackToLesson: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: Ch04StraightLightObservationPage(
            key: ValueKey('light-round-$_round'),
            scenario: list[_round],
            showSettlement: false,
            ui: _ui,
            onCompared: (ok) {
              if (ok) _correct++;
              _results.add(ok);
              setState(() => _roundDone = true);
            },
          ),
        ),
        if (_roundDone)
          Material(
            child: LxButton.primary(
              key: const Key('light-series-next'),
              onPressed: () => setState(() {
                _round++;
                _roundDone = false;
              }),
              label: _round == list.length - 1 ? _t('finish') : _t('next'),
            ),
          ),
      ],
    );
  }
}
