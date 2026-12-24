import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';

/// 本科报告问题入口（C-IN-80，决定 0092）：把共通 FeedbackButton 挂到各片页与玩法页顶栏。
/// 契约先行：默认用假客户端记录提交；上线时由入口注入 IdentityFeedbackClient。
FeedbackClient chemistryFeedbackClient = FakeFeedbackClient();

/// 本科常见错误项（实验步骤与单位）。
const chemistryFeedbackTemplates = FeedbackTemplatePack(
  commonErrors: [
    FeedbackElement('step', '实验步骤'),
    FeedbackElement('unit', '单位'),
    FeedbackElement('formula', '化学式或方程式'),
    FeedbackElement('phenomenon', '实验现象'),
  ],
  correctionExample: '这里的实验步骤错了，应该先检查装置气密性再装药品。',
  ratingExample: '我觉得这一段好懂，因为实验一步一步讲得很清楚。',
);

/// 顶栏「报告问题」按钮。[targetId] 为玩法或片名；[sceneId] 为本页状态标识；
/// [recentOps] 为最近操作（至多 5 步，只记类型与选项编号）。
class ChemReportButton extends StatelessWidget {
  const ChemReportButton({
    super.key,
    required this.targetId,
    this.kind = FeedbackTargetKind.game,
    this.unit,
    this.lesson,
    this.sceneId = 'page',
    this.recentOps = const [],
    this.elements = const [],
    this.answerCandidates = const [],
  });

  final String targetId;
  final FeedbackTargetKind kind;
  final String? unit;
  final String? lesson;
  final String sceneId;
  final List<String> recentOps;
  final List<FeedbackElement> elements;
  final List<String> answerCandidates;

  @override
  Widget build(BuildContext context) => FeedbackButton(
    role: FeedbackRole.student,
    client: chemistryFeedbackClient,
    templates: chemistryFeedbackTemplates,
    contextBuilder: () => FeedbackContext(
      subject: 'chemistry',
      targetKind: kind,
      targetId: targetId,
      unit: unit,
      lesson: lesson,
      sceneId: sceneId,
      recentOps: recentOps,
      elements: elements,
      answerCandidates: answerCandidates,
    ),
  );
}
