/// 首页「继续学」要直接进入的位置（科目 + 单元 + 课）。
///
/// hub 在跳到科目入口前 [ResumeRequest.set]，科目入口加载完成后 [ResumeRequest.take]
/// 一次（取走即清空，只对同一科目有效）并直接打开该单元（有课号时再进到那一课）。
/// 取不到（没有这一单元、课，或本科没接）就留在科目首页，不报错。
class ResumeTarget {
  const ResumeTarget({
    required this.subject,
    required this.unitNo,
    this.lessonNo,
  });

  /// 科目 wireName，如 `math`。
  final String subject;

  /// 单元序号（从 1 起）。
  final int unitNo;

  /// 课序号（从 1 起）；null 表示只到单元。
  final int? lessonNo;

  @override
  String toString() => 'ResumeTarget($subject, u$unitNo, l$lessonNo)';
}

class ResumeRequest {
  ResumeRequest._();

  static ResumeTarget? _pending;

  /// 记下要直达的位置（覆盖上一次未取走的）。
  static void set(ResumeTarget target) => _pending = target;

  /// 取走 [subject] 的待办位置；没有或科目不同返回 null。取走后清空。
  static ResumeTarget? take(String subject) {
    final p = _pending;
    if (p == null || p.subject != subject) return null;
    _pending = null;
    return p;
  }

  static ResumeTarget? get peek => _pending;

  static void clear() => _pending = null;
}
