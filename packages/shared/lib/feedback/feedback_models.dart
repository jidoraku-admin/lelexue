/// 纠错评价入口的数据模型与客户端接口（决定 0092；docs/architecture/shared/feedback.md）。
library feedback_models;

enum FeedbackRole { teacher, student, parent }

enum FeedbackTargetKind { video, game }

enum FeedbackType { correction, rating }

/// 错在哪（0092 第 11 条）。
enum FeedbackWrongKind {
  wrongAnswer('wrong_answer', '答案不对'),
  wrongCharOrPinyin('wrong_char_or_pinyin', '字或读音不对'),
  wrongPictureSound('wrong_picture_sound', '图或声不对'),
  unclear('unclear', '说法不清'),
  other('other', '其他');

  const FeedbackWrongKind(this.wire, this.label);
  final String wire;
  final String label;
}

/// 评价理由（0092 第 12 条）。
enum FeedbackReason {
  fun('fun', '好玩'),
  clear('clear', '清楚'),
  tooHard('too_hard', '太难'),
  tooEasy('too_easy', '太简单'),
  tooLong('too_long', '太长'),
  cantHear('cant_hear', '听不清'),
  cantSee('cant_see', '看不清'),
  stuck('stuck', '卡住');

  const FeedbackReason(this.wire, this.label);
  final String wire;
  final String label;
}

enum FeedbackRating {
  good('good', '好'),
  ok('ok', '一般'),
  bad('bad', '不好');

  const FeedbackRating(this.wire, this.label);
  final String wire;
  final String label;
}

/// 「应该是什么」选「我不确定」时的取值（学生、家长可用，老师不可）。
const String feedbackUnsure = 'unsure';

/// 画面或题目上可点选的元素（「错的地方」）。
class FeedbackElement {
  const FeedbackElement(this.id, this.label);
  final String id;
  final String label;
}

/// 位置与上下文。由接入方传入科目、单元、课、目标；秒数、状态、最近操作自动带。
class FeedbackContext {
  FeedbackContext({
    required this.subject,
    required this.targetKind,
    required this.targetId,
    this.unit,
    this.lesson,
    this.positionSec,
    this.sceneId,
    List<String> recentOps = const [],
    this.elements = const [],
    this.answerCandidates = const [],
    this.appVersion,
  }) : recentOps = recentOps.length > 5
           ? List.unmodifiable(recentOps.sublist(recentOps.length - 5))
           : List.unmodifiable(recentOps);

  /// english/math/chinese/physics/chemistry/shared
  final String subject;
  final FeedbackTargetKind targetKind;

  /// 片名或玩法 id。
  final String targetId;
  final String? unit;
  final String? lesson;

  /// 视频暂停时的秒数。
  final int? positionSec;

  /// 视频当时画面标识，或游戏状态标识。
  final String? sceneId;

  /// 游戏最近至多 5 步（只记类型与选项编号）。
  final List<String> recentOps;
  final List<FeedbackElement> elements;

  /// 有候选答案的题直接点选。
  final List<String> answerCandidates;
  final String? appVersion;

  /// 有位置：视频要有秒数或画面标识；游戏要有状态标识或最近操作。
  bool get hasPosition => targetKind == FeedbackTargetKind.video
      ? (positionSec != null || (sceneId?.isNotEmpty ?? false))
      : ((sceneId?.isNotEmpty ?? false) || recentOps.isNotEmpty);

  FeedbackContext copyWith({
    int? positionSec,
    String? sceneId,
    String? unit,
    String? lesson,
  }) =>
      FeedbackContext(
        subject: subject,
        targetKind: targetKind,
        targetId: targetId,
        unit: unit ?? this.unit,
        lesson: lesson ?? this.lesson,
        positionSec: positionSec ?? this.positionSec,
        sceneId: sceneId ?? this.sceneId,
        recentOps: recentOps,
        elements: elements,
        answerCandidates: answerCandidates,
        appVersion: appVersion,
      );
}

/// 各科提供的常见错误项与好例子（0092 第 15 条）；换版本只换数据。
class FeedbackTemplatePack {
  const FeedbackTemplatePack({
    this.commonErrors = const [],
    this.correctionExample = '这里的读音错了，应该是 yuè。',
    this.ratingExample = '我觉得这一段好懂，因为讲得很清楚。',
  });

  /// 本科常见错误项（如语文：字、拼音；英语：发音、拼写）。
  final List<FeedbackElement> commonErrors;
  final String correctionExample;
  final String ratingExample;
}

/// 提交内容。
class FeedbackSubmission {
  FeedbackSubmission({
    required this.role,
    required this.context,
    required this.type,
    this.wrongTarget,
    this.wrongKind,
    this.expected,
    this.textbookPage,
    this.reasons = const [],
    this.rating,
    this.text,
  });

  final FeedbackRole role;
  final FeedbackContext context;
  final FeedbackType type;
  final String? wrongTarget;
  final FeedbackWrongKind? wrongKind;
  final String? expected;
  final String? textbookPage;
  final List<FeedbackReason> reasons;
  final FeedbackRating? rating;
  final String? text;

  /// 提交前还缺什么（空表示齐全）。与服务端 evidence_missing 规则一致。
  List<String> missing() {
    final m = <String>[];
    if (!context.hasPosition) m.add('位置');
    if (type == FeedbackType.correction) {
      if ((wrongTarget ?? '').isEmpty) m.add('错的地方');
      if (wrongKind == null) m.add('错在哪');
      final e = expected ?? '';
      if (e.isEmpty || (e == feedbackUnsure && role == FeedbackRole.teacher)) {
        m.add('应该是什么');
      }
    } else {
      if (rating == null) m.add('好/一般/不好');
      if (reasons.isEmpty) m.add('理由');
    }
    return m;
  }

  Map<String, Object?> toJson() => {
    'target_kind': context.targetKind.name,
    'subject': context.subject,
    'unit': context.unit,
    'lesson': context.lesson,
    'target_id': context.targetId,
    'position_sec': context.positionSec,
    'kind': type == FeedbackType.correction ? 'correction' : 'rating',
    'wrong_target': wrongTarget,
    'wrong_kind': wrongKind?.wire,
    'expected': expected,
    'textbook_page': role == FeedbackRole.teacher ? textbookPage : null,
    'reasons': [for (final r in reasons) r.wire],
    'rating': rating?.wire,
    'scene_id': context.sceneId,
    'recent_ops': context.recentOps,
    'text': (text == null || text!.isEmpty) ? null : text,
    'app_version': context.appVersion,
  };
}

/// [queued]：这次没发出去，已存在本机，之后会自动重发。
enum FeedbackResult { ok, rateLimited, evidenceMissing, piiSuspected, failed, queued }

/// 提交接口。生产实现走 Identity 客户端（POST /feedback，身份由服务端判定）；测试用 [FakeFeedbackClient]。
abstract class FeedbackClient {
  Future<FeedbackResult> submit(FeedbackSubmission s);
}

/// 假客户端：记录提交，返回预设结果。
class FakeFeedbackClient implements FeedbackClient {
  FakeFeedbackClient({this.result = FeedbackResult.ok});
  FeedbackResult result;
  final List<FeedbackSubmission> submitted = [];

  @override
  Future<FeedbackResult> submit(FeedbackSubmission s) async {
    submitted.add(s);
    return result;
  }
}
