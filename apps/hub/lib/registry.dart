import 'package:material_ui/material_ui.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_chemistry/entry.dart' as chemistry;
import 'package:lelexue_chinese/entry.dart' as chinese;
import 'package:lelexue_english/entry.dart' as english;
import 'package:lelexue_math/entry.dart' as math;
import 'package:lelexue_physics/entry.dart' as physics;

/// 学科入口签名（契约第 2 节）。学科在 P1/P2 中按此导出 buildSubjectEntry。
typedef SubjectEntryBuilder = Widget Function({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
});

/// 带学段参数的学科入口签名（hub-contract 8.2 第一步）。
/// `stage` 为 null 表示学科使用自身起步学段（0007）。学科在 S-19-c 中按需导出。
typedef StagedSubjectEntryBuilder = Widget Function({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  String? Function()? sessionToken,
});

/// 带版本与册的入口签名（textbook-edition-contract 2.2）：在 [StagedSubjectEntryBuilder]
/// 上多两个可选参数。学科完成按册读数据后登记；未登记的学科 hub 不传版本与册。
typedef VolumeSubjectEntryBuilder = Widget Function({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  String? Function()? sessionToken,
  String? edition,
  String? volume,
});

/// 学科注册项（契约第 2 节）。定义放在 hub 内，因为入口需要 Flutter Widget，
/// packages/shared 是纯 Dart 包。
class SubjectModule {
  const SubjectModule({
    required this.code,
    required this.displayName,
    this.entry,
    this.stagedEntry,
    this.volumeEntry,
    this.editionsAsset,
  });

  final SubjectCode code;
  final String displayName;

  /// 学科入口；未接入时为 null，hub 显示占位页。
  final SubjectEntryBuilder? entry;

  /// 带学段参数的入口；学科完成 S-19-c 后登记。非 null 时优先于 [entry]。
  final StagedSubjectEntryBuilder? stagedEntry;

  /// 带版本与册的入口；非 null 且选定了册时优先于 [stagedEntry]。
  final VolumeSubjectEntryBuilder? volumeEntry;

  /// 该科 editions.json 的资源路径（如 packages/lelexue_math/assets/editions.json）；
  /// null 表示学科尚未迁移，hub 不显示版本、年级、册导航。
  final String? editionsAsset;

  /// 入口是否已接入（任一入口非 null）。
  bool get hasEntry =>
      stagedEntry != null || volumeEntry != null || entry != null;

  /// 构建学科入口。有 [stagedEntry] 时传入 [stage] 与 [sessionToken]（S-49-b，
  /// 每次请求时取当前会话令牌，未登录返回 null）；否则忽略它们走旧入口。
  Widget? build({
    required UserId userId,
    required VoidCallback onExit,
    Stage? stage,
    String? Function()? sessionToken,
    String? edition,
    String? volume,
  }) {
    final withVolume = volumeEntry;
    if (withVolume != null && edition != null && volume != null) {
      return withVolume(
        userId: userId,
        subject: code,
        onExit: onExit,
        stage: stage,
        sessionToken: sessionToken,
        edition: edition,
        volume: volume,
      );
    }
    final staged = stagedEntry;
    if (staged != null) {
      return staged(
        userId: userId,
        subject: code,
        onExit: onExit,
        stage: stage,
        sessionToken: sessionToken,
      );
    }
    final legacy = entry;
    if (legacy == null) return null;
    return legacy(userId: userId, subject: code, onExit: onExit);
  }
}

/// 静态注册表，顺序固定：英语、数学、语文、物理、化学。
const List<SubjectModule> subjectRegistry = [
  SubjectModule(
    code: SubjectCode.english,
    displayName: '英语',
    stagedEntry: english.buildSubjectEntry,
  ),
  SubjectModule(
    code: SubjectCode.math,
    displayName: '数学',
    stagedEntry: math.buildSubjectEntry,
    editionsAsset: 'packages/lelexue_math/assets/editions.json',
  ),
  SubjectModule(
    code: SubjectCode.chinese,
    displayName: '语文',
    stagedEntry: chinese.buildSubjectEntry,
    volumeEntry: chinese.buildSubjectEntry,
  ),
  SubjectModule(
    code: SubjectCode.physics,
    displayName: '物理',
    stagedEntry: physics.buildSubjectEntry,
    volumeEntry: physics.buildSubjectEntry,
    editionsAsset: 'packages/lelexue_physics/assets/data/editions.json',
  ),
  SubjectModule(
    code: SubjectCode.chemistry,
    displayName: '化学',
    stagedEntry: chemistry.buildSubjectEntry,
  ),
];

SubjectModule? findSubject(String wireName) {
  for (final m in subjectRegistry) {
    if (m.code.wireName == wireName) return m;
  }
  return null;
}
