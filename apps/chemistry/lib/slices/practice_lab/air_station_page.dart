import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/practice_lab_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// 微型空气质量检测站：自己选传感器、接线，去不同地点试测，接错或选错就测不出，
/// 回去改了再测；至少测两个地点后，用读数评价哪里的空气最差。不限时。
class AirStationPage extends StatefulWidget {
  const AirStationPage({super.key, required this.scoring, required this.spec});

  final ChemistryScoring scoring;
  final AirStationSpec spec;

  @override
  State<AirStationPage> createState() => _AirStationPageState();
}

class _AirStationPageState extends State<AirStationPage> {
  final Set<String> _chosen = {};
  late final List<String?> _chain = List.filled(
    widget.spec.chainAnswer.length,
    null,
  );
  final Map<String, StationReading> _tested = {};
  String? _lastSite;
  int _failed = 0;
  int _wrongEval = 0;
  bool _recorded = false;
  String? _evalMsg;
  bool _done = false;

  /// 这里两种污染物都要测：缺一种传感器，读数不全，不能评价。
  List<String> get _missing => [
    for (final e in widget.spec.pollutants.entries)
      if (!widget.spec.sensors.any(
        (x) => _chosen.contains(x.id) && x.detects == e.key,
      ))
        e.value,
  ];

  void _test(StationSite site) {
    final r = readStation(widget.spec, _chosen, _chain, site);
    setState(() {
      _lastSite = site.id;
      if (r.ok) {
        _tested[site.id] = r;
      } else {
        _failed++;
        _tested.remove(site.id);
      }
      _lastReading = r;
    });
  }

  StationReading? _lastReading;

  void _eval(StationSite site) {
    final s = widget.spec;
    final ok = site.id == s.evalAnswerSite;
    if (!_recorded) {
      _recorded = true;
      widget.scoring.recordAnswer(
        knowledgePointId: s.knowledgePointId,
        level: s.level,
        newContext: false,
        correct: ok && _wrongEval == 0,
        answeredAt: DateTime.now().toUtc(),
        questionId: 'air-station',
      );
    }
    if (ok) {
      setState(() => _done = true);
    } else {
      setState(() {
        _wrongEval++;
        _evalMsg = '${site.name}的读数还不是最高的，再对比一下各地点的读数。';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    if (_done) {
      final first = _failed == 0 && _wrongEval == 0;
      return LessonScaffold(
        subject: 'chemistry',
        title: s.title,
        report: ChemReportButton(targetId: s.title),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: first ? 1 : 3,
          total: first ? 1 : 5,
          learned: [
            SettlementLearnedItem(title: '微型空气质量检测站', explanation: s.explain),
          ],
        ),
      );
    }
    final r = _lastReading;
    return LessonScaffold(
      subject: 'chemistry',
      title: s.title,
      report: ChemReportButton(targetId: s.title),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.scenario,
              key: const Key('as-intro'),
              style: const TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 12),
            const Text(
              '① 选传感器（可多选）',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in s.sensors)
                  Tooltip(
                    message: e.desc,
                    child: FilterChip(
                      key: Key('as-sensor-${e.id}'),
                      label: Text(e.name),
                      selected: _chosen.contains(e.id),
                      onSelected: (v) => setState(() {
                        v ? _chosen.add(e.id) : _chosen.remove(e.id);
                        // 换了传感器，之前的读数作废，要重新测。
                        _tested.clear();
                        _lastReading = null;
                      }),
                    ),
                  ),
              ],
            ),
            for (final e in s.sensors)
              Text(
                '${e.name}：${e.desc}',
                style: const TextStyle(fontSize: 12, color: LxColors.text),
              ),
            const SizedBox(height: 12),
            const Text(
              '② 接线：数据从左往右传，每一格选一个部件',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (var i = 0; i < _chain.length; i++)
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('第 ${i + 1} 格'),
                  for (final p in s.chainParts)
                    ChoiceChip(
                      key: Key('as-slot-$i-$p'),
                      label: Text(p),
                      selected: _chain[i] == p,
                      onSelected: (_) => setState(() => _chain[i] = p),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            const Text(
              '③ 去不同地点试测',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final site in s.sites)
                  ActionChip(
                    key: Key('as-site-${site.id}'),
                    label: Text(
                      _tested.containsKey(site.id)
                          ? '${site.name} ✓'
                          : site.name,
                    ),
                    onPressed: () => _test(site),
                  ),
              ],
            ),
            if (r != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${s.sites.firstWhere((e) => e.id == _lastSite).name}：\n${r.lines.join('\n')}',
                  key: const Key('as-result'),
                  style: TextStyle(
                    color: r.ok ? LxColors.text : const Color(0xFFC62828),
                  ),
                ),
              ),
            if (_tested.length >= 2 && _missing.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '学校这里要查的污染物有：${s.pollutants.values.join('、')}。还没有测到：${_missing.join('、')}，'
                  '回去加上对应的传感器，再把地点重新测一遍，才能比较。',
                  key: const Key('as-missing'),
                  style: const TextStyle(color: Color(0xFFC62828)),
                ),
              ),
            if (_tested.length >= 2 && _missing.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '已测的读数：',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final e in _tested.entries)
                Text(
                  '${s.sites.firstWhere((x) => x.id == e.key).name}：'
                  '${e.value.lines.join('；')}',
                  style: const TextStyle(fontSize: 13, color: LxColors.text),
                ),
              const SizedBox(height: 8),
              Text(
                '④ ${s.evalQuestion}',
                key: const Key('as-eval'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final site in s.sites.where(
                    (x) => _tested.containsKey(x.id),
                  ))
                    ActionChip(
                      key: Key('as-eval-${site.id}'),
                      label: Text(site.name),
                      onPressed: () => _eval(site),
                    ),
                ],
              ),
              if (_evalMsg != null)
                Text(
                  _evalMsg!,
                  key: const Key('as-eval-msg'),
                  style: const TextStyle(color: Color(0xFFC62828)),
                ),
            ],
            const SizedBox(height: 10),
            const Text(
              '地点和读数只是示意，不是课本数据，也不是真实监测值。',
              style: TextStyle(fontSize: 12, color: LxColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
