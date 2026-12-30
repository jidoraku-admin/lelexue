/// 「看故事」故事片数据与播放抽象（S-59-f，私有库生产方案第 2 节，0043、0083）。
/// 视频不进应用包；地址前缀只在 [StoryFilmConfig] 一处配置。
library story_film;

/// 视频地址前缀的唯一配置点。测试期指向 jidoraku03 经 Cloudflare Tunnel 开放的只读地址，
/// 正式上线前换云存储时只改这里（或在应用启动时给 [baseUrl] 赋值）。
class StoryFilmConfig {
  const StoryFilmConfig._();

  /// 构建参数入口（S-76-m）：
  /// flutter build web --dart-define=LELEXUE_FILM_BASE_URL=https://films.example.com/v1/
  /// 地址不写死在代码里，存放位置确定后只改构建参数（或启动时给 [baseUrl] 赋值）。
  static const String buildTimeBaseUrl =
      String.fromEnvironment('LELEXUE_FILM_BASE_URL');

  /// 为空表示尚未配置：相对地址无法解析，播放组件会走加载失败的替代内容
  /// （各科退回原来的图标卡片或文字讲解，不留空白）。
  static String baseUrl = buildTimeBaseUrl;

  /// 绝对地址（http/https 开头）原样返回；相对地址拼在 [baseUrl] 后。未配置前缀时返回 null。
  static Uri? resolve(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Uri.tryParse(url);
    }
    if (baseUrl.isEmpty) return null;
    final base = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    final rel = url.startsWith('/') ? url.substring(1) : url;
    return Uri.tryParse('$base$rel');
  }
}

/// 一条字幕：起止时间与文字。
class StoryFilmCue {
  const StoryFilmCue(this.start, this.end, this.text);
  final Duration start;
  final Duration end;
  final String text;

  factory StoryFilmCue.fromJson(Map<String, dynamic> j) => StoryFilmCue(
        Duration(milliseconds: (j['startMs'] as num).toInt()),
        Duration(milliseconds: (j['endMs'] as num).toInt()),
        j['text'] as String,
      );
}

/// 单元目录里的 storyFilm 数据项：片子编号、片名、地址、字幕、封面、时长、版本。
class StoryFilm {
  const StoryFilm({
    required this.id,
    required this.title,
    required this.url,
    required this.duration,
    this.cues = const [],
    this.coverUrl,
    this.version = 1,
  });

  final String id;
  final String title;
  final String url;
  final Duration duration;
  final List<StoryFilmCue> cues;
  final String? coverUrl;

  /// 封面地址：数据里写了 cover 就用它；没写时按片子地址推出——同目录同名，把 .mp4 换成 .jpg
  /// （例：en/en-u1-story-01-xxx-v6.mp4 → en/en-u1-story-01-xxx-v6.jpg）。取不到图时卡片退回灰底图标。
  String? get effectiveCoverUrl {
    final c = coverUrl;
    if (c != null && c.isNotEmpty) return c;
    return url.toLowerCase().endsWith('.mp4')
        ? '${url.substring(0, url.length - 4)}.jpg'
        : null;
  }

  final int version;

  /// 没有这一项（null）就不显示卡片。字段缺失或类型不对时也返回 null，不抛错。
  static StoryFilm? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      final j = Map<String, dynamic>.from(raw);
      final cues = (j['subtitles'] as List? ?? const [])
          .map(
              (e) => StoryFilmCue.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return StoryFilm(
        id: j['id'] as String,
        title: j['title'] as String,
        url: j['url'] as String,
        duration: Duration(seconds: (j['durationSec'] as num).toInt()),
        cues: cues,
        coverUrl: j['cover'] as String?,
        version: (j['version'] as num?)?.toInt() ?? 1,
      );
    } catch (_) {
      return null;
    }
  }

  /// 某一时刻应显示的字幕，没有则 null。
  String? subtitleAt(Duration position) {
    for (final c in cues) {
      if (position >= c.start && position < c.end) return c.text;
    }
    return null;
  }
}

/// 打开片子的等待上限：超过就按打不开处理，收起成一行提示。
const Duration kFilmOpenTimeout = Duration(seconds: 12);

/// 播放后端抽象：应用侧用 video_player 等实现，共通包不绑定具体插件，测试用假实现。
/// 约定：网页与手机都要支持直接播放与拖动进度（seekTo）。
abstract class StoryFilmBackend {
  /// 打开地址，失败时抛出异常。不得自动播放。
  Future<void> open(Uri uri);
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Duration get position;
  Duration get duration;
  bool get isPlaying;
  bool get isFinished;

  /// 播放状态变化通知（位置、播放/暂停、结束）。
  void addListener(void Function() listener);
  void removeListener(void Function() listener);
  Future<void> dispose();
}

typedef StoryFilmBackendFactory = StoryFilmBackend Function();
