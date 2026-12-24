// 物理「报告问题」入口（PH-IN-80，决定 0092；共通组件 S-72-b）。
// 把 shared 的 FeedbackButton 挂进讲解片页、故事片页和各玩法页的 LessonScaffold.report 槽，
// 不改玩法与学习路径。生产客户端由平台侧在启动时注入（IdentityFeedbackClient）；未注入时用假客户端。
import 'package:flutter/widgets.dart';
import 'package:shared/feedback/feedback.dart';

/// 全局客户端；平台侧启动时替换，测试可注入。
FeedbackClient physicsFeedbackClient = FakeFeedbackClient();

/// 本科常见错误项：实验步骤与单位（元素 id 稳定，供后台归类）。
const physicsFeedbackTemplates = FeedbackTemplatePack(
  commonErrors: [
    FeedbackElement('step', '实验步骤'),
    FeedbackElement('unit', '单位'),
  ],
  correctionExample: '这里的单位错了，应该是 m/s。',
  ratingExample: '我觉得这一段好懂，因为实验做得很清楚。',
);

/// 顶栏入口。[targetId] 为片名或玩法 id；[sceneId] 取片名或当前状态标识；
/// [recentOps] 返回最近操作（至多 5 步，只记类型与选项编号），点开时才取。
Widget physicsReportButton({
  required String targetId,
  required FeedbackTargetKind kind,
  String? unit,
  String? lesson,
  String Function()? sceneId,
  List<String> Function()? recentOps,
  List<FeedbackElement> elements = const [],
  List<String> answerCandidates = const [],
  VoidCallback? onOpen,
  VoidCallback? onClosed,
}) => FeedbackButton(
  role: FeedbackRole.student,
  client: physicsFeedbackClient,
  templates: physicsFeedbackTemplates,
  onOpen: onOpen,
  onClosed: onClosed,
  contextBuilder: () => FeedbackContext(
    subject: 'physics',
    targetKind: kind,
    targetId: targetId,
    unit: unit,
    lesson: lesson,
    sceneId: sceneId?.call() ?? targetId,
    recentOps: recentOps?.call() ?? const [],
    elements: elements,
    answerCandidates: answerCandidates,
  ),
);
