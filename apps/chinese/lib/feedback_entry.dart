// 语文「报告问题」入口（CH-135，决定 0092；共通组件 S-72-b）。
// 把 shared 的 FeedbackButton 挂进片页和各玩法页的 LessonScaffold.report 槽，不改玩法与学习路径。
// 生产客户端由平台侧启动时注入；未注入时用假客户端。
import 'package:flutter/widgets.dart';
import 'package:shared/feedback/feedback.dart';

/// 全局客户端；平台侧启动时替换，测试可注入。
FeedbackClient chineseFeedbackClient = FakeFeedbackClient();

/// 本科常见错误项：字与拼音（元素 id 稳定，供后台归类）。
const chineseFeedbackTemplates = FeedbackTemplatePack(
  commonErrors: [
    FeedbackElement('char', '字'),
    FeedbackElement('pinyin', '拼音'),
  ],
  correctionExample: '这个字的拼音错了，应该读 shān。',
  ratingExample: '我觉得这一段好懂，因为字词讲得很清楚。',
);

/// 顶栏入口。[targetId] 为片名或玩法 id；[sceneId] 缺省取 [targetId]。
Widget chineseReportButton({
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
  client: chineseFeedbackClient,
  templates: chineseFeedbackTemplates,
  onOpen: onOpen,
  onClosed: onClosed,
  contextBuilder: () => FeedbackContext(
    subject: 'chinese',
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
