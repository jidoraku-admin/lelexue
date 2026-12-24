import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/english_edition.dart';

/// 英语讲解清单位置（EN-T-322）。
String explainManifestAsset() =>
    '${englishEditionBase('assets/data')}/explain_manifest.json';

/// 单元代码（如「Unit 1」）＋课号（1～3）→ 讲解清单里的课号（如 u1-a）。
String? explainLessonId(String unitCode, int lessonNumber) {
  final m = RegExp(
    r'^unit\s*(\d+)$',
    caseSensitive: false,
  ).firstMatch(unitCode.trim());
  if (m == null || lessonNumber < 1 || lessonNumber > 3) return null;
  return 'u${m.group(1)}-${String.fromCharCode(0x60 + lessonNumber)}';
}

/// 读讲解清单取一课；读不到、解析失败或没有这一课都返回 null（直接进分屏学习）。
Future<ExplainLesson?> loadExplainLesson(
  String unitCode,
  int lessonNumber,
) async {
  final id = explainLessonId(unitCode, lessonNumber);
  if (id == null) return null;
  try {
    final raw = jsonDecode(
      await englishBundle.loadString(explainManifestAsset()),
    );
    return ExplainManifest.tryFromJson(raw)?.lesson(id);
  } catch (_) {
    return null;
  }
}

/// 「学」页讲解（EN-T-322）：共通讲解播放器；缺片时文字兜底；内容在宽屏居中限宽。
/// 点「学会了」返回 true。
class ExplainPage extends StatelessWidget {
  const ExplainPage({super.key, required this.lesson, this.backendFactory});

  final ExplainLesson lesson;
  final StoryFilmBackendFactory? backendFactory;

  static StoryFilmBackend _defaultBackend() => VideoPlayerStoryFilmBackend();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      appBar: AppBar(
        title: const Text('先听讲解'),
        actions: [englishReportButton(gameId: 'explain')],
      ),
      body: LxContentFrame(
        maxWidth: 960,
        child: Padding(
          padding: EdgeInsets.all(wide ? 32 : 16),
          child: ExplainPlayer(
            key: const Key('english-explain'),
            lesson: lesson,
            backendFactory: backendFactory ?? _defaultBackend,
            onDone: () => Navigator.of(context).pop(true),
          ),
        ),
      ),
    );
  }
}
