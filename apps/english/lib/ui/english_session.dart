import 'package:shared/exam.dart' show ExamSpec, ExamSync;
import 'package:material_ui/material_ui.dart';

import '../data/mastery_publisher.dart';
import '../domain/student_identity.dart';

/// 英语入口的会话：把 hub 传入的学生身份提供给子树（EN-T-091，WBS 17.6）。
/// 子树内的页面通过 [EnglishSession.identityOf] 读取；没有会话（独立运行）时返回 [NoStudentIdentity]。
class EnglishSession extends InheritedWidget {
  const EnglishSession({
    super.key,
    required this.identity,
    required super.child,
    this.masterySender,
    this.examSyncFor,
  });

  final StudentIdentity identity;

  /// 掌握事件发送函数（WBS 10.4）；null 表示未配置，事件留在本地队列。
  final MasteryPublisherSender? masterySender;

  /// 考试成绩同步（决定 0099）；开关 LELEXUE_EXAM_SYNC 关闭或无令牌时返回 null。
  final ExamSync? Function(ExamSpec spec)? examSyncFor;

  static ExamSync? examSyncOf(BuildContext context, ExamSpec spec) =>
      context
          .dependOnInheritedWidgetOfExactType<EnglishSession>()
          ?.examSyncFor
          ?.call(spec);

  static MasteryPublisherSender? masterySenderOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<EnglishSession>()
          ?.masterySender;

  static StudentIdentity identityOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EnglishSession>()?.identity ??
      const NoStudentIdentity();

  @override
  bool updateShouldNotify(EnglishSession oldWidget) =>
      oldWidget.identity.userId != identity.userId;
}
