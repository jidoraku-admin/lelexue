// 英语「报告问题」入口（EN-T-390，决定 0092；共通组件 S-72-b）。
// 把 shared 的 FeedbackButton 挂进故事片页和各玩法页的 LessonScaffold.report 槽，
// 不改玩法与学习路径。生产客户端由平台侧启动时注入（IdentityFeedbackClient）；未注入时用假客户端。
import 'package:flutter/widgets.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/story_film/story_film_all.dart' show StoryFilmFeedback;

/// 全局客户端；平台侧启动时替换，测试可注入。
FeedbackClient englishFeedbackClient = FakeFeedbackClient();

/// 本科常见错误项：发音与拼写（元素 id 稳定，供后台归类）。
const englishFeedbackTemplates = FeedbackTemplatePack(
  commonErrors: [
    FeedbackElement('pronunciation', '发音'),
    FeedbackElement('spelling', '拼写'),
  ],
  correctionExample: '这个单词的拼写错了，应该是 apple。',
  ratingExample: '我觉得这个玩法好懂，因为单词和图片对得很清楚。',
);

/// 玩法页顶栏入口。[gameId] 为玩法 id；[questionId] 为当前题或句子的 id（带上后后台能对到具体哪一题）；[stateId] 为本题状态标识；
/// [recentOps] 返回最近操作（至多 5 步，只记类型与选项编号），点开时才取。
Widget englishReportButton({
  required String gameId,
  String? unit,
  String? lesson,
  String Function()? stateId,
  String? questionId,
  List<String> Function()? recentOps,
  List<FeedbackElement> elements = const [
    FeedbackElement('question', '题目'),
    FeedbackElement('options', '选项'),
  ],
  VoidCallback? onOpen,
  VoidCallback? onClosed,
}) => FeedbackButton(
  role: FeedbackRole.student,
  client: englishFeedbackClient,
  templates: englishFeedbackTemplates,
  onOpen: onOpen,
  onClosed: onClosed,
  contextBuilder: () => FeedbackContext(
    subject: 'english',
    targetKind: FeedbackTargetKind.game,
    targetId: gameId,
    unit: unit,
    lesson: lesson,
    sceneId:
        stateId?.call() ?? (questionId != null ? '$gameId:$questionId' : 'game:$gameId'),
    recentOps: recentOps?.call() ?? const [],
    elements: elements,
  ),
);

/// 故事片页配置（秒数由播放组件自动带）。
StoryFilmFeedback englishFilmFeedback({required String filmId, String? unit}) =>
    StoryFilmFeedback(
      role: FeedbackRole.student,
      client: englishFeedbackClient,
      templates: englishFeedbackTemplates,
      context: FeedbackContext(
        subject: 'english',
        targetKind: FeedbackTargetKind.video,
        targetId: filmId,
        unit: unit,
        elements: const [
          FeedbackElement('picture', '画面'),
          FeedbackElement('subtitle', '字幕'),
          FeedbackElement('sound', '声音'),
        ],
      ),
    );
