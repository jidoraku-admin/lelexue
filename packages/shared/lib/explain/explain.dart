/// 通用讲解数据（S-63-c，决定 0082、0083、0003/0012）。
/// 每课一份讲解脚本（是什么/为什么/演示三问）＋片段清单（clip manifest）＋可选互动演示。
/// 本文件不含任何一科、任何一课的内容；课只是数据。教材内容只写提要，不放原文。
library explain;

import '../story_film/story_film.dart' show StoryFilmCue;

/// 讲解脚本的三问文字，也是缺片时的文字讲解兜底。
class ExplainScript {
  const ExplainScript(
      {required this.what, required this.why, required this.demo});
  final String what;
  final String why;
  final String demo;

  static ExplainScript? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final what = raw['what'], why = raw['why'], demo = raw['demo'];
    if (what is! String || why is! String || demo is! String) return null;
    if (what.trim().isEmpty || why.trim().isEmpty || demo.trim().isEmpty) {
      return null;
    }
    return ExplainScript(what: what, why: why, demo: demo);
  }

  List<MapEntry<String, String>> get sections =>
      [MapEntry('是什么', what), MapEntry('为什么', why), MapEntry('演示', demo)];
}

/// 一课在整部片里的后续一段（起止都必须填且止点晚于起点，否则这一段被忽略）。
class ExplainSegment {
  const ExplainSegment(this.start, this.end);
  final Duration start;
  final Duration end;

  static List<ExplainSegment> listFromJson(Object? raw) {
    if (raw is! List) return const [];
    final out = <ExplainSegment>[];
    for (final e in raw) {
      if (e is! Map) continue;
      final s = ExplainClip.secToDuration(e['startSec']);
      final t = ExplainClip.secToDuration(e['endSec']);
      if (s != null && t != null && t > s) out.add(ExplainSegment(s, t));
    }
    return out;
  }
}

/// 片段清单里的一条。字段与各科 explain-videos.md 一致：
/// lessonId、scriptPath、videoPath、durationSec、reviewedBy、reviewedAt；
/// 可选 startSec、endSec（决定 0095）：一部单元讲解片挂到多课时，本课只放这一段，没填就从头放。
class ExplainClip {
  const ExplainClip({
    required this.id,
    required this.lessonId,
    required this.scriptPath,
    required this.videoPath,
    required this.duration,
    this.reviewedBy,
    this.reviewedAt,
    this.captions = const [],
    this.subtitles = const [],
    this.start,
    this.end,
    this.more = const [],
  });

  /// 本课这段在整部片里的起止（可选，决定 0095）。为空表示从头放、放到结尾。
  final Duration? start;
  final Duration? end;

  /// 本课在整部片里的后续段（可选）：第一段放完自动接下一段，如一课的内容在片里被别的课隔开。
  /// 清单里写 `moreSegments: [{startSec, endSec}]`；不写就只有 start/end 这一段，旧写法照常。
  final List<ExplainSegment> more;

  /// 只放整部片里的一段（填了起或止）。
  bool get hasRange => start != null || end != null;

  /// 清单里的秒数（可带小数）转成时长；缺、非数字或负数都当没填。
  static Duration? secToDuration(Object? v) {
    if (v is! num || v < 0) return null;
    return Duration(milliseconds: (v * 1000).round());
  }

  final String id;
  final String lessonId;
  final String scriptPath;

  /// 成片资源路径；为空表示还没出片（占位）。
  final String videoPath;

  /// 封面地址：与片子同目录同名，把 .mp4 换成 .jpg（规则同故事片）。取不到图时保持原来的米色底。
  String? get coverPath => videoPath.toLowerCase().endsWith('.mp4')
      ? '${videoPath.substring(0, videoPath.length - 4)}.jpg'
      : null;
  final Duration duration;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  /// 配音文本（分段）。
  final List<String> captions;

  /// 带时间的字幕（清单里的 subtitles，每条 startMs/endMs/text）；为空表示没有字幕，不显示字幕开关。
  final List<StoryFilmCue> subtitles;

  /// 某一时刻应显示的字幕，没有则 null。
  String? subtitleAt(Duration position) {
    for (final c in subtitles) {
      if (position >= c.start && position < c.end) return c.text;
    }
    return null;
  }

  /// 「成片每条须人看」：没有人看签名与时间的片不得上线播放。
  bool get isReviewed =>
      (reviewedBy?.trim().isNotEmpty ?? false) && reviewedAt != null;

  /// 可播放：有成片路径且已人看通过。
  bool get isPlayable => videoPath.trim().isNotEmpty && isReviewed;

  static ExplainClip? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      final at = raw['reviewedAt'];
      return ExplainClip(
        id: (raw['id'] ?? raw['lessonId']) as String,
        lessonId: raw['lessonId'] as String,
        scriptPath: (raw['scriptPath'] as String?) ?? '',
        videoPath: (raw['videoPath'] as String?) ?? '',
        duration:
            Duration(seconds: ((raw['durationSec'] as num?) ?? 0).toInt()),
        reviewedBy: raw['reviewedBy'] as String?,
        reviewedAt: at is String ? DateTime.tryParse(at) : null,
        captions: [
          for (final c in (raw['captions'] as List? ?? const [])) c as String
        ],
        subtitles: [
          for (final e in (raw['subtitles'] as List? ?? const []))
            if (e is Map &&
                e['startMs'] is num &&
                e['endMs'] is num &&
                e['text'] is String)
              StoryFilmCue.fromJson(Map<String, dynamic>.from(e))
        ]..sort((a, b) => a.start.compareTo(b.start)),
        start: secToDuration(raw['startSec']),
        end: secToDuration(raw['endSec']),
        more: ExplainSegment.listFromJson(raw['moreSegments']),
      );
    } catch (_) {
      return null;
    }
  }
}

/// 互动演示的引用：模板名＋填空数据。模板名见 `ExplainTemplates`。
class ExplainDemoSpec {
  const ExplainDemoSpec({required this.template, required this.data});
  final String template;
  final Map<String, dynamic> data;

  static ExplainDemoSpec? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final t = raw['template'], d = raw['data'];
    if (t is! String || d is! Map) return null;
    return ExplainDemoSpec(template: t, data: Map<String, dynamic>.from(d));
  }
}

/// 一课的讲解：脚本＋片段（可多条）＋互动演示（可无）。
class ExplainLesson {
  const ExplainLesson({
    required this.lessonId,
    required this.title,
    required this.script,
    this.clips = const [],
    this.demo,
  });
  final String lessonId;
  final String title;
  final ExplainScript script;
  final List<ExplainClip> clips;
  final ExplainDemoSpec? demo;

  /// 第一条可播放的片；没有则 null（播放器走文字兜底）。
  ExplainClip? get playableClip {
    for (final c in clips) {
      if (c.isPlayable) return c;
    }
    return null;
  }

  static ExplainLesson? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      final script = ExplainScript.tryFromJson(raw['script']);
      if (script == null) return null;
      return ExplainLesson(
        lessonId: raw['lessonId'] as String,
        title: raw['title'] as String,
        script: script,
        clips: [
          for (final c in (raw['clips'] as List? ?? const []))
            if (ExplainClip.tryFromJson(c) case final clip?) clip
        ],
        demo: ExplainDemoSpec.tryFromJson(raw['demo']),
      );
    } catch (_) {
      return null;
    }
  }
}

/// 一科一册的讲解清单：`{schema, subject, lessons:[...]}`。坏条目跳过，不抛错。
class ExplainManifest {
  const ExplainManifest({required this.subject, required this.lessons});
  final String subject;
  final List<ExplainLesson> lessons;

  static ExplainManifest? tryFromJson(Object? raw) {
    if (raw is! Map || raw['subject'] is! String) return null;
    final seen = <String>{};
    final lessons = <ExplainLesson>[];
    for (final e in (raw['lessons'] as List? ?? const [])) {
      final l = ExplainLesson.tryFromJson(e);
      if (l != null && seen.add(l.lessonId)) lessons.add(l);
    }
    return ExplainManifest(subject: raw['subject'] as String, lessons: lessons);
  }

  ExplainLesson? lesson(String lessonId) {
    for (final l in lessons) {
      if (l.lessonId == lessonId) return l;
    }
    return null;
  }
}
