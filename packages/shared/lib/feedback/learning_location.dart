import 'feedback_models.dart';

/// 当前学习位置：科目、册、单元、课、页面（题号）。
///
/// 反馈表单没有文字框，只能靠位置字段定位问题。反馈入口没有自己传单元、课时，
/// [fill] 从这里补上，免得每个入口（五科共约 240 处）都要自己传。
/// 各科只在少数几处设置：进入科目 → [enterSubject]，进入单元 → [enterUnit]，
/// 进入课 → [enterLesson]，换页或换题 → [setPage]。
class LearningLocation {
  LearningLocation._();

  static String? _subject;
  static String? _edition;
  static String? _volume;
  static String? _unit;
  static String? _lesson;
  static String? _page;

  static String? get subject => _subject;
  static String? get edition => _edition;
  static String? get volume => _volume;
  static String? get unit => _unit;
  static String? get lesson => _lesson;
  static String? get page => _page;

  /// 进入某科（清掉上一科和上一课的位置）。
  static void enterSubject(String subject, {String? edition, String? volume}) {
    _subject = subject;
    _edition = edition;
    _volume = volume;
    _unit = null;
    _lesson = null;
    _page = null;
  }

  /// 进入某单元（清掉课和页面）。
  static void enterUnit(String subject, String unit) {
    if (_subject != subject) enterSubject(subject);
    _unit = unit;
    _lesson = null;
    _page = null;
  }

  /// 进入某课（单元也一并设上，免得直达时只设了课）。
  static void enterLesson(String subject, String unit, String lesson) {
    if (_subject != subject) enterSubject(subject);
    _unit = unit;
    _lesson = lesson;
    _page = null;
  }

  /// 换页或换题（题号、页面名）。
  static void setPage(String? page) => _page = page;

  /// 离开学习（回首页等）时清空。
  static void clear() {
    _subject = _edition = _volume = _unit = _lesson = _page = null;
  }

  /// 给反馈上下文补位置：只补空的字段，且只在科目一致时补（防止串科）。
  static FeedbackContext fill(FeedbackContext c) {
    if (_subject != null && _subject != c.subject) return c;
    String? pick(String? own, String? loc) =>
        (own == null || own.isEmpty) ? loc : own;
    final unit = pick(c.unit, _unit);
    final lesson = pick(c.lesson, _lesson);
    final scene = pick(c.sceneId, _page);
    if (unit == c.unit && lesson == c.lesson && scene == c.sceneId) return c;
    return c.copyWith(unit: unit, lesson: lesson, sceneId: scene);
  }

  static void resetForTest() => clear();
}
