// MA-100：纠错评价入口（决定 0092；S-72-b 共通组件）。
// 数学统一的报告问题接入：客户端由平台注入（默认假客户端，契约先行），
// 本科常见错误项（算式与得数）与好例子随模板数据提供。
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/story_film/story_film_all.dart' show StoryFilmFeedback;

/// 数学的反馈客户端持有者。平台启动时把 [IdentityFeedbackClient] 赋给 [client]；
/// 未注入前用假客户端，入口照常显示。
class MathFeedback {
  MathFeedback._();

  static FeedbackClient client = FakeFeedbackClient();
  static FeedbackRole role = FeedbackRole.student;

  /// 本科常见错误项：算式与得数；每种模板一个好例子。
  static const templates = FeedbackTemplatePack(
    commonErrors: [
      FeedbackElement('expression', '算式'),
      FeedbackElement('result', '得数'),
      FeedbackElement('unit', '单位'),
      FeedbackElement('figure', '图形'),
    ],
    correctionExample: '这一题的得数不对，应该是 36。',
    ratingExample: '我觉得这个玩法好懂，因为一步一步讲得很清楚。',
  );

  /// 讲解片或故事片页的配置（秒数由播放组件自动带）。
  static StoryFilmFeedback forFilm({
    required String filmId,
    int? unit,
    int? lesson,
  }) => StoryFilmFeedback(
    role: role,
    client: client,
    templates: templates,
    context: FeedbackContext(
      subject: 'math',
      targetKind: FeedbackTargetKind.video,
      targetId: filmId,
      unit: unit?.toString(),
      lesson: lesson?.toString(),
      elements: const [
        FeedbackElement('picture', '画面'),
        FeedbackElement('subtitle', '字幕'),
        FeedbackElement('sound', '声音'),
      ],
    ),
  );

  /// 玩法页的入口：[stateId] 为本题状态标识，[recentOps] 为最近操作（至多 5 步）。
  static Widget forGame({
    required String gameId,
    int? unit,
    int? lesson,
    String? Function()? stateId,
    List<String> Function()? recentOps,
  }) => FeedbackButton(
    role: role,
    client: client,
    templates: templates,
    contextBuilder: () => FeedbackContext(
      subject: 'math',
      targetKind: FeedbackTargetKind.game,
      targetId: gameId,
      unit: unit?.toString(),
      lesson: lesson?.toString(),
      sceneId: stateId?.call() ?? 'game:$gameId',
      recentOps: recentOps?.call() ?? const [],
      elements: const [
        FeedbackElement('question', '题目'),
        FeedbackElement('options', '选项'),
      ],
    ),
  );
}
