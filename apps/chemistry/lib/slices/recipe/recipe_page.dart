import '../../content/option_shuffle.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/recipe_data.dart';
import '../../learn/challenge_progress.dart';
import '../report_entry.dart';

/// 「实验配方」闯关页（C-IN-15）：按正确步骤完成虚拟实验。
/// 无倒计时、无扣血、无排名；选错只给温和文字再回到该步；游戏结束给「你刚才用到的道理」。
/// 提高档连续选错 2 次自动降为标准档并给提示（设计「不累」第 5 条）。
/// [onlySteps] 非空时为错题回收小关：只重做这些步骤，做对后从待回收中移除。
class RecipePage extends StatefulWidget {
  const RecipePage({
    super.key,
    required this.recipe,
    required this.progress,
    this.onlySteps,
  });

  final Recipe recipe;
  final ChallengeProgress progress;
  final Set<String>? onlySteps;

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  RecipeTier? _tier;
  int _index = 0;
  bool _hintShown = false;
  int _streakWrong = 0;
  String? _message;
  String? _lastWhy;
  bool _done = false;
  bool _downgraded = false;

  late final List<RecipeStep> _steps = [
    for (final s in widget.recipe.steps)
      if (widget.onlySteps == null || widget.onlySteps!.contains(s.id)) s,
  ];

  bool get _recycle => widget.onlySteps != null;

  List<String> _options(RecipeStep s, int index) {
    final all = [...s.wrongs, if (_tier == RecipeTier.advanced) s.distractor];
    // 正确项位置按步骤 id 种子洗牌，避免总在固定位置。
    all.add(s.correct);
    // C-IN-70：按步骤在配方中的序号轮转正确项位置，8 步 3 选项时每位 2～3 步。
    final slot = widget.recipe.steps.indexOf(s);
    final sh = placeOptions(s.id, all, all.length - 1, slot < 0 ? index : slot);
    return sh.options;
  }

  Future<void> _pick(RecipeStep s, String option) async {
    if (option == s.correct) {
      setState(() {
        _lastWhy = s.why;
        _message = null;
        _hintShown = _tier == RecipeTier.basic;
        _streakWrong = 0;
        _downgraded = false;
        _index++;
      });
      if (_index >= _steps.length) {
        if (_recycle) {
          await widget.progress.clearWrong(
            widget.recipe.lessonShortId,
            _steps.map((e) => e.id),
          );
        } else {
          await widget.progress.markCleared(
            widget.recipe.lessonShortId,
            _tier!.name,
          );
        }
        if (mounted) setState(() => _done = true);
      }
      return;
    }
    await widget.progress.addWrong(widget.recipe.lessonShortId, s.id);
    if (!mounted) return;
    setState(() {
      _streakWrong++;
      _message = s.nudge;
      if (_tier == RecipeTier.advanced && _streakWrong >= 2) {
        _tier = RecipeTier.standard;
        _hintShown = true;
        _downgraded = true;
        _streakWrong = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    return LessonScaffold(
      subject: 'chemistry',
      title: _recycle ? '错题回收 · ${r.title}' : r.title,
      report: ChemReportButton(
        targetId: _recycle ? '错题回收 · ${r.title}' : r.title,
      ),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      body: _tier == null
          ? _buildTierChoice(r)
          : _done
          ? _buildDone(r)
          : _buildStep(),
    );
  }

  Widget _buildTierChoice(Recipe r) {
    return ListView(
      children: [
        LxCard(
          child: Text(
            r.intro,
            key: const Key('recipe-intro'),
            style: const TextStyle(color: LxColors.text),
          ),
        ),
        const SizedBox(height: 12),
        const Text('选一档（自选，不排名）：', style: TextStyle(color: LxColors.text)),
        const SizedBox(height: 8),
        for (final t in RecipeTier.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LxButton.subject(
              'chemistry',
              key: Key('recipe-tier-${t.name}'),
              label: t.label,
              onPressed: () => setState(() {
                _tier = t;
                _hintShown = t == RecipeTier.basic;
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildStep() {
    final s = _steps[_index];
    final tier = _tier!;
    return ListView(
      children: [
        Text(
          '第 ${_index + 1} / ${_steps.length} 步',
          key: const Key('recipe-progress'),
          style: const TextStyle(color: LxColors.text),
        ),
        if (_lastWhy != null) ...[
          const SizedBox(height: 4),
          Text(
            '上一步：$_lastWhy',
            key: const Key('recipe-last-why'),
            style: const TextStyle(color: LxColors.text),
          ),
        ],
        const SizedBox(height: 12),
        LxCard(
          large: true,
          child: Text(
            s.prompt,
            key: const Key('recipe-prompt'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final o in _options(s, _index))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ChoiceTile(
              subject: 'chemistry',
              label: o,
              onTap: () => _pick(s, o),
            ),
          ),
        if (_downgraded)
          const Text(
            '已为你换成标准档，提示已打开，慢慢来。',
            key: Key('recipe-downgraded'),
            style: TextStyle(color: LxColors.text),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: LxCard(
              color: LxColors.explainBg,
              padding: const EdgeInsets.all(12),
              child: Text(
                '提示：$_message',
                key: const Key('recipe-nudge'),
                style: const TextStyle(color: LxColors.text),
              ),
            ),
          ),
        if (_hintShown)
          Text(
            '想一想：${s.hint}',
            key: const Key('recipe-hint'),
            style: const TextStyle(color: LxColors.text),
          )
        else if (tier == RecipeTier.standard)
          LxButton.secondary(
            key: const Key('recipe-hint-button'),
            label: '看提示',
            expand: false,
            onPressed: () => setState(() => _hintShown = true),
          ),
      ],
    );
  }

  Widget _buildDone(Recipe r) {
    final points = _recycle ? [for (final s in _steps) s.why] : r.takeaway;
    return ListView(
      children: [
        const Center(child: Mascot(MascotPose.happy, size: 120)),
        Text(
          _recycle ? '这些步骤都回收好了' : '实验完成！',
          key: const Key('recipe-done'),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: LxColors.text,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '你刚才用到的道理：',
          key: Key('recipe-takeaway-title'),
          style: TextStyle(color: LxColors.text),
        ),
        for (final p in points)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('· $p', style: const TextStyle(color: LxColors.text)),
          ),
        const SizedBox(height: 16),
        LxButton.primary(
          key: const Key('recipe-back'),
          label: '返回',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
