import '../core/subject_code.dart';

/// 五科统一「学会了／待加强」一页的数据契约（S-75-a，决定 0094）。
/// 只含知识点数与直达课，不含个人信息、排名或分数；用词只用「学会了」「再玩一次更牢」。

/// 一个「再玩一次更牢」的知识点及直达课。
class ReplayItem {
  ReplayItem({required this.id, required this.title, required this.lessonRoute}) {
    if (id.trim().isEmpty) throw ArgumentError.value(id, 'id', 'must not be empty');
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be empty');
    }
    if (lessonRoute.trim().isEmpty) {
      throw ArgumentError.value(lessonRoute, 'lessonRoute', 'must not be empty');
    }
  }

  final String id;

  /// 孩子看得懂的名称，不显示编码。
  final String title;

  /// 直达该课的学科内路由，由各科定义，hub 原样交给导航。
  final String lessonRoute;
}

/// 某一科提供的「学会了／待加强」数据。
class SubjectLearned {
  SubjectLearned({
    required this.subject,
    required this.learnedCount,
    this.replay = const [],
  }) {
    if (learnedCount < 0) {
      throw ArgumentError.value(learnedCount, 'learnedCount', 'must be >= 0');
    }
  }

  final SubjectCode subject;

  /// 已学会的知识点数（字词、知识点等，按各科口径）。
  final int learnedCount;

  /// 再玩一次更牢的知识点，顺序由各科决定（建议最需要的在前）。
  final List<ReplayItem> replay;

  int get replayCount => replay.length;

  /// 空进度：既没学会也没有要再玩的。
  bool get isEmpty => learnedCount == 0 && replay.isEmpty;

  /// 全部学会：有学会的，且没有要再玩的。
  bool get allLearned => learnedCount > 0 && replay.isEmpty;
}

/// 各科实现本接口注入；读取失败的科由调用方略过，不影响其他科。
abstract class LearnedOverviewProvider {
  SubjectCode get subject;

  /// [studentId] 为空读当前登录孩子本机进度；家长查看名下学生时传学生编号（只读，不含个人信息）。
  Future<SubjectLearned> load({String? studentId});
}
