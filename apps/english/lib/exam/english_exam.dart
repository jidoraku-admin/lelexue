// 英语考试适配：单元测试、期中、期末（决定 0096/0097）。
// 组卷、评分、存储、页面和整场流程都用共通 packages/shared/lib/exam；这里只接英语的数据、开放条件和听音题。
// 换版本、换册只换数据：版本目录读 [englishEditionDir]，册读 [englishVolumeId]。
import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/persistent_progress_storage.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';
import '../data/progress_store.dart';
import '../data/question_type_bank.dart';
import '../data/unit_index.dart';
import '../data/unit_repository.dart';
import '../domain/lesson_catalog.dart';
import '../domain/progress.dart';
import '../domain/unit.dart';
import '../domain/unlock_all.dart';
import '../ui/english_session.dart';

/// 当前册（取自 englishVolume，换册只换数据，不写死册号）。
String get englishVolumeId => englishVolume.volume;

String _examDir() => 'assets/data/exam';
String _prefix() => 'en-$englishEditionDir-$englishVolumeId';

String englishExamSpecPath() => '${_examDir()}/english-$englishEditionDir-$englishVolumeId-exam-spec.json';

/// 单元考试专用题文件：普通选择题、听音题。可没有。
List<String> englishExamItemFiles(String unitId) {
  final n = unitId.replaceFirst('u', 'unit');
  return [
    '${_examDir()}/${_prefix()}-$n-exam-items.json',
    '${_examDir()}/${_prefix()}-$n-exam-listening-items.json',
  ];
}

/// 「Unit 3」→「u03」。认不出返回 null。
String? englishExamUnitId(String unitCode) {
  final m = RegExp(r'^unit\s*(\d+)$', caseSensitive: false).firstMatch(unitCode.trim());
  if (m == null) return null;
  return 'u${int.parse(m.group(1)!).toString().padLeft(2, '0')}';
}

/// 考试里的课编号（如 u1-a）→ 单元号、课号（1～3）。
({int unit, int lesson})? englishExamLessonRef(String lessonId) {
  final m = RegExp(r'^u(\d+)-([a-c])$').firstMatch(lessonId);
  if (m == null) return null;
  return (unit: int.parse(m.group(1)!), lesson: m.group(2)!.codeUnitAt(0) - 0x60);
}

Future<ExamSpec> loadEnglishExamSpec() async =>
    JsonExamSpecSource((edition, volume) => englishBundle.loadString(
          '${_examDir()}/english-$edition-$volume-exam-spec.json',
        )).load(editionId: englishEditionDir, volume: englishVolumeId);

Future<List<ExamQuestion>> loadEnglishExamBank(Iterable<String> unitIds) =>
    loadExamBank([for (final u in unitIds) ...englishExamItemFiles(u)], englishBundle.loadString);

/// 开放条件：本单元各课（有题的）都达到 2★。没到不锁死，只提示还差几课；全解锁开关恒开放。
ExamReadiness englishUnitReadiness(Unit unit, Progress progress, Map<String, String> banks) {
  final lessons = lessonsOf(unit, banks: banks);
  final remaining = lessons.where((l) => lessonStars(progress, l, unit: unit) < 2).length;
  return ExamReadiness(
    ready: englishUnlockAll || remaining == 0,
    remainingLessons: englishUnlockAll ? 0 : remaining,
    unlockAll: englishUnlockAll,
  );
}

/// 期中、期末：范围内各单元都读一遍进度，累计还差几课。
Future<ExamReadiness> englishScopeReadiness(Iterable<UnitIndexEntry> units) async {
  var remaining = 0;
  for (final e in units) {
    final unit = await const UnitRepository().load(e.assetPath);
    final banks = await const QuestionTypeBankRepository().load(e.assetPath);
    final progress = await ProgressStore(unitCode: unit.code).load();
    remaining += englishUnitReadiness(unit, progress, banks).remainingLessons;
  }
  return ExamReadiness(
    ready: englishUnlockAll || remaining == 0,
    remainingLessons: englishUnlockAll ? 0 : remaining,
    unlockAll: englishUnlockAll,
  );
}

/// 听音题（params.audio）：题干上方一个播放按钮，可重复听；没有录音的题不显示。
Widget? englishExamFigure(BuildContext context, ExamQuestion q) {
  final audio = q.params['audio'];
  if (audio is! String || audio.isEmpty) return null;
  return EnglishExamAudioButton(key: ValueKey('exam-audio-${q.id}'), asset: audio);
}

class EnglishExamAudioButton extends StatefulWidget {
  const EnglishExamAudioButton({super.key, required this.asset});

  /// 包内路径，如 audio/nice.wav。
  final String asset;

  @override
  State<EnglishExamAudioButton> createState() => _EnglishExamAudioButtonState();
}

class _EnglishExamAudioButtonState extends State<EnglishExamAudioButton> {
  AudioPlayer? _player;
  bool _failed = false;

  Future<void> _play() async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await playEnglishAsset(_player!, widget.asset);
      if (_failed && mounted) setState(() => _failed = false);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        FilledButton.icon(
          key: const Key('exam-audio-play'),
          onPressed: _play,
          icon: const Icon(Icons.volume_up),
          label: const Text('听一听'),
          style: FilledButton.styleFrom(minimumSize: const Size(120, 56)),
        ),
        if (_failed)
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text('声音没有放出来，再点一次试试'),
          ),
      ]),
    );
  }
}

/// 打开一场考试。[onStudyLesson] 给「回去补学」：参数是考试里的课编号（如 u1-a）。
Future<void> openEnglishExam(
  BuildContext context, {
  required ExamScope scope,
  required String title,
  required ExamSpec spec,
  required List<ExamQuestion> bank,
  required ExamReadiness readiness,
  required void Function(String lessonId) onStudyLesson,
}) {
  final uid = EnglishSession.identityOf(context).userId;
  final user = UserId((uid == null || uid.trim().isEmpty) ? 'local-guest' : uid);
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (ctx) => ExamFlow(
        subject: SubjectCode.english,
        scope: scope,
        title: title,
        spec: spec,
        bank: bank,
        userId: user,
        storage: ProgressStorageHolder.current,
        readiness: readiness,
        figureBuilder: englishExamFigure,
        onStudyLesson: (id) {
          Navigator.of(ctx).pop();
          onStudyLesson(id);
        },
        onExit: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}
