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

/// 课程 id（chemistry.g9.v1.u02.l1）里的单元号（"2"）；认不出返回 null。
String? chemFeedbackUnit(String? lessonId) {
  final m = RegExp(r'\.u0*(\d+)\.').firstMatch(lessonId ?? '');
  return m?.group(1);
}

/// 反馈用的目标标识：服务端只收字母数字和 _.:-，页面标题是中文，不能直接用。
/// 有课时用「课编号:页面标题的稳定短码」，没有课时用「chem:短码」；页面本身靠 sceneId 与课定位。
String chemFeedbackTargetId(String title, String? lessonId, {String? questionId}) {
  // 有题号（题目或关卡 id）时直接用题号，管理员端能对到具体哪一题。
  if (questionId != null && RegExp(r'^[A-Za-z0-9_.:\-]{1,64}$').hasMatch(questionId)) {
    return questionId;
  }
  if (RegExp(r'^[A-Za-z0-9_.:\-]{1,64}$').hasMatch(title)) return title;
  var h = 0x811c9dc5;
  for (final c in title.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  final code = 'p${h.toRadixString(16)}';
  final base = (lessonId != null && lessonId.isNotEmpty) ? lessonId : 'chem';
  final t = '$base:$code';
  return t.length > 64 ? t.substring(t.length - 64) : t;
}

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
    this.questionId,
    this.recentOps = const [],
    this.elements = const [],
    this.answerCandidates = const [],
  });

  final String targetId;
  final FeedbackTargetKind kind;
  final String? unit;
  final String? lesson;
  final String sceneId;

  /// 当前题或关卡的 id；有就作为反馈的题号。
  final String? questionId;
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
      targetId: chemFeedbackTargetId(targetId, lesson ?? LearningLocation.lesson, questionId: questionId),
      unit: unit ?? chemFeedbackUnit(lesson ?? LearningLocation.lesson) ?? LearningLocation.unit,
      lesson: lesson ?? LearningLocation.lesson,
      sceneId: sceneId,
      recentOps: recentOps,
      elements: elements,
      answerCandidates: answerCandidates,
    ),
  );
}
