// 第五章工坊「制作望远镜」页面：搭建（DragBuildView）→ 预测物镜成像 → 调间距检验 → 归纳。
// 无计时、答错不扣经验；情境为界面模拟，不做真实器件操作指导。
import 'core/catalog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/drag_build_view.dart';

import 'ch05_lens_image_observation.dart';
import 'ch05_workshop_telescope.dart';

class Ch05WorkshopTelescopePage extends StatefulWidget {
  const Ch05WorkshopTelescopePage({super.key, required this.data});

  final TelescopeData data;

  @override
  State<Ch05WorkshopTelescopePage> createState() =>
      _Ch05WorkshopTelescopePageState();
}

class _Ch05WorkshopTelescopePageState extends State<Ch05WorkshopTelescopePage> {
  late final DragBuildEngine _engine;
  bool _built = false;
  int? _predict;
  bool _predictSubmitted = false;
  int? _gap;
  int? _summary;
  int _attempt = 0;

  TelescopeData get _d => widget.data;

  @override
  void initState() {
    super.initState();
    _engine = DragBuildEngine()..start(_d.toConfig(onAnswer: (_) {}));
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  int get _objFocal => _d.part(_engine.placements['objective']!).focal!;
  int get _eyeFocal => _d.part(_engine.placements['eyepiece']!).focal!;

  void _onBuilt(BuildResult r) {
    _attempt++;
    if (r.completed) setState(() => _built = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${PhysicsCatalog.current.unit(5).chapterLabel} 工坊 · ${_d.title}（3★）')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_d.text('intro')),
          const SizedBox(height: 8),
          if (_built)
            Text(_d.text('builtNote'))
          else
            DragBuildView(engine: _engine, onSubmitted: _onBuilt),
          if (!_built) Text(_d.text('buildHint')),
          if (_built) ..._predictSection(),
          if (_built && _predictSubmitted) ..._testSection(),
          if (_gap != null) ..._summarySection(),
          const SizedBox(height: 12),
          Text(_d.safetyTip),
        ],
      ),
    );
  }

  List<Widget> _predictSection() {
    final r = objectiveImage(_d, _objFocal);
    final ok = _predict != null && predictionMatches(_predict!, r);
    return [
      const Divider(),
      Text(
        _d.text('predictPrompt', {
          'object': _d.objectName,
          'distance': _d.objectDistance,
          'focal': _objFocal,
        }),
      ),
      for (var i = 0; i < _d.predictOptions.length; i++)
        ListTile(
          title: Text(_d.predictOptions[i]),
          leading: Icon(
            _predict == i
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          onTap: _predictSubmitted ? null : () => setState(() => _predict = i),
        ),
      if (!_predictSubmitted)
        FilledButton(
          onPressed: _predict == null
              ? null
              : () => setState(() => _predictSubmitted = true),
          child: const Text('提交预测'),
        )
      else
        Text(
          ok
              ? _d.text('predictRight', {'result': describeResult(r)})
              : _d.text('predictWrong', {'result': describeResult(r)}),
        ),
    ];
  }

  List<Widget> _testSection() {
    return [
      const Divider(),
      Text(_d.text('testPrompt', {'object': _d.objectName})),
      Wrap(
        spacing: 8,
        children: [
          for (final o in _d.gapOffsets)
            ChoiceChip(
              label: Text('${gapCm(_objFocal, _eyeFocal, o)} 厘米'),
              selected: _gap == o,
              onSelected: (_) => setState(() => _gap = o),
            ),
        ],
      ),
      if (_gap != null)
        Text(
          '间距 ${gapCm(_objFocal, _eyeFocal, _gap!)} 厘米：'
          '${gapText(gapQuality(_gap!))}。'
          '${_gap == 0 ? _d.text('gapBest') : ''}',
        ),
    ];
  }

  List<Widget> _summarySection() {
    return [
      const Divider(),
      Text(_d.summaryQuestion),
      for (var i = 0; i < _d.summaryOptions.length; i++)
        ListTile(
          title: Text(_d.summaryOptions[i]),
          leading: Icon(
            _summary == i
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          onTap: () => setState(() => _summary = i),
        ),
      if (_summary != null)
        Text(
          _summary == _d.summaryAnswer
              ? _d.text('summaryRight')
              : _d.text('summaryWrong'),
        ),
      if (_summary == _d.summaryAnswer) _starsText(),
    ];
  }

  Widget _starsText() {
    final r = objectiveImage(_d, _objFocal);
    final ok = _predict != null && predictionMatches(_predict!, r);
    final stars = telescopeStars(attempt: _attempt, predictionOk: ok);
    return Text(
      '工坊完成！本关 $stars★（搭建第 $_attempt 次通过，预测${ok ? '正确' : '有偏差'}）。',
      key: const Key('w5-stars'),
    );
  }
}
