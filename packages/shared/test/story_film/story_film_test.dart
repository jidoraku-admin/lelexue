import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/story_film/story_film_all.dart';

class FakeBackend implements StoryFilmBackend {
  FakeBackend({this.failOpen = false});
  final bool failOpen;
  final _ls = <void Function()>[];
  Uri? opened;
  bool played = false;
  Duration _pos = Duration.zero;
  bool _playing = false;
  bool _fin = false;

  void _n() {
    for (final l in List.of(_ls)) {
      l();
    }
  }

  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
    opened = uri;
  }

  @override
  Future<void> play() async {
    played = true;
    _playing = true;
    _fin = false;
    _n();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _n();
  }

  @override
  Future<void> seekTo(Duration p) async {
    _pos = p;
    _n();
  }

  void finish() {
    _playing = false;
    _fin = true;
    _n();
  }

  @override
  Duration get position => _pos;
  @override
  Duration get duration => const Duration(seconds: 60);
  @override
  bool get isPlaying => _playing;
  @override
  bool get isFinished => _fin;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

const _film = StoryFilm(
  id: 'math-g7-u1',
  title: '小灯灯的难题',
  url: 'math/math-g7-u1.mp4',
  duration: Duration(seconds: 60),
  cues: [StoryFilmCue(Duration.zero, Duration(seconds: 5), '从前有一盏灯')],
);

Widget _wrap(Widget c) => MaterialApp(home: Scaffold(body: c));

void main() {
  coverUrlTests();
  group('S-76-m 启动配置入口', () {
    test('构建参数决定初始地址：未传为空（各科退回图标卡片），传了则可解析', () {
      final saved = StoryFilmConfig.baseUrl;
      addTearDown(() => StoryFilmConfig.baseUrl = saved);
      StoryFilmConfig.baseUrl = StoryFilmConfig.buildTimeBaseUrl;
      if (StoryFilmConfig.buildTimeBaseUrl.isEmpty) {
        expect(StoryFilmConfig.resolve('math/a.mp4'), isNull);
      } else {
        expect(StoryFilmConfig.resolve('math/a.mp4'), isNotNull);
      }
    });

    test('启动时赋值：相对地址拼在前缀后，绝对地址原样返回', () {
      final saved = StoryFilmConfig.baseUrl;
      addTearDown(() => StoryFilmConfig.baseUrl = saved);
      StoryFilmConfig.baseUrl = 'https://films.example.com/v1';
      expect(StoryFilmConfig.resolve('math/a.mp4').toString(),
          'https://films.example.com/v1/math/a.mp4');
      expect(StoryFilmConfig.resolve('https://x.com/a.mp4').toString(),
          'https://x.com/a.mp4');
    });
  });

  setUp(() => StoryFilmConfig.baseUrl = 'https://films.example.com/v1');
  tearDown(() => StoryFilmConfig.baseUrl = '');

  test('地址前缀只在一处配置', () {
    expect(StoryFilmConfig.resolve('math/a.mp4').toString(),
        'https://films.example.com/v1/math/a.mp4');
    expect(StoryFilmConfig.resolve('https://x.com/a.mp4').toString(),
        'https://x.com/a.mp4');
    StoryFilmConfig.baseUrl = '';
    expect(StoryFilmConfig.resolve('math/a.mp4'), isNull);
  });

  test('storyFilm 数据项解析；缺失或坏数据不显示', () {
    expect(StoryFilm.tryFromJson(null), isNull);
    expect(StoryFilm.tryFromJson({'id': 1}), isNull);
    final f = StoryFilm.tryFromJson({
      'id': 'a',
      'title': 't',
      'url': 'u.mp4',
      'durationSec': 90,
      'cover': 'c.jpg',
      'version': 2,
      'subtitles': [
        {'startMs': 0, 'endMs': 1000, 'text': 'hi'}
      ],
    })!;
    expect(f.duration.inSeconds, 90);
    expect(f.subtitleAt(const Duration(milliseconds: 500)), 'hi');
    expect(f.subtitleAt(const Duration(seconds: 2)), isNull);
  });

  testWidgets('卡片：无片不显示；有片点击才触发', (t) async {
    var opened = 0;
    await t
        .pumpWidget(_wrap(StoryFilmCard(film: null, onOpen: () => opened++)));
    expect(find.text('看故事'), findsNothing);
    await t
        .pumpWidget(_wrap(StoryFilmCard(film: _film, onOpen: () => opened++)));
    expect(find.text('小灯灯的难题'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(opened, 0);
    await t.tap(find.text('小灯灯的难题'));
    expect(opened, 1);
  });

  testWidgets('故事片页：报告问题入口暂停并带当前秒数', (t) async {
    final b = FakeBackend();
    final c = FakeFeedbackClient();
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      film: _film,
      backendFactory: () => b,
      onFinishedGoLesson: () {},
      onFallback: () {},
      feedback: StoryFilmFeedback(
        role: FeedbackRole.student,
        client: c,
        context: FeedbackContext(
            subject: 'math',
            targetKind: FeedbackTargetKind.video,
            targetId: _film.id,
            elements: const [FeedbackElement('sub', '字幕')]),
      ),
    )));
    await t.pump();
    await t.tap(find.text('播放'));
    await t.pump();
    expect(b.isPlaying, isTrue);
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(b.isPlaying, isFalse);
    await t.tap(find.byKey(const Key('target:字幕')));
    await t.tap(find.byKey(const Key('kind:说法不清')));
    await t.tap(find.byKey(const Key('expected:我不确定')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(c.submitted.single.toJson()['position_sec'], 0);
    expect(c.submitted.single.toJson()['target_id'], 'math-g7-u1');
  });

  testWidgets('播放器：不自动播放，可播放、暂停、拖动、重看；外挂字幕默认不显示，可打开', (t) async {
    final b = FakeBackend();
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      film: _film,
      backendFactory: () => b,
      onFinishedGoLesson: () {},
      onFallback: () {},
    )));
    await t.pump();
    expect(b.opened.toString(),
        'https://films.example.com/v1/math/math-g7-u1.mp4');
    expect(b.played, isFalse);
    // 决定 0095：画面里已有字幕，外挂字幕默认不显示，点「显示字幕」才出现
    expect(find.text('从前有一盏灯'), findsNothing);
    await t.tap(find.text('显示字幕'));
    await t.pump();
    expect(find.text('从前有一盏灯'), findsOneWidget);
    await t.tap(find.text('隐藏字幕'));
    await t.pump();
    expect(find.text('从前有一盏灯'), findsNothing);
    await t.tap(find.text('播放'));
    await t.pump();
    expect(b.isPlaying, isTrue);
    await t.tap(find.text('暂停'));
    await t.pump();
    expect(b.isPlaying, isFalse);
    await b.seekTo(const Duration(seconds: 30));
    await t.pump();
    expect(find.text('0:30 / 1:00'), findsOneWidget);
    await t.tap(find.text('重看'));
    await t.pump();
    expect(b.position, Duration.zero);
    expect(b.isPlaying, isTrue);
  });

  testWidgets('播放器：showSubtitles 为 true 时一打开就显示字幕；无字幕数据不出开关', (t) async {
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      film: _film,
      backendFactory: FakeBackend.new,
      onFinishedGoLesson: () {},
      onFallback: () {},
      showSubtitles: true,
    )));
    await t.pump();
    expect(find.text('从前有一盏灯'), findsOneWidget);
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      key: const ValueKey('noCues'),
      film: const StoryFilm(
          id: 'x', title: 'x', url: 'x.mp4', duration: Duration(seconds: 9)),
      backendFactory: FakeBackend.new,
      onFinishedGoLesson: () {},
      onFallback: () {},
    )));
    await t.pump();
    expect(find.byKey(const Key('storyFilmSubtitleToggle')), findsNothing);
  });

  testWidgets('播放器：可跳过；看完出现「去学第一课」且可重看', (t) async {
    final b = FakeBackend();
    var go = 0, skip = 0;
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      film: _film,
      backendFactory: () => b,
      onFinishedGoLesson: () => go++,
      onSkip: () => skip++,
      onFallback: () {},
    )));
    await t.pump();
    await t.tap(find.text('跳过'));
    expect(skip, 1);
    expect(find.text('去学第一课'), findsNothing);
    b.finish();
    await t.pump();
    await t.tap(find.text('去学第一课'));
    expect(go, 1);
    expect(find.text('重看'), findsOneWidget);
  });

  testWidgets('加载失败或未配置前缀：退回替代内容', (t) async {
    var fb = 0;
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      film: _film,
      backendFactory: () => FakeBackend(failOpen: true),
      onFinishedGoLesson: () {},
      onFallback: () => fb++,
    )));
    await t.pump();
    expect(fb, 1);

    StoryFilmConfig.baseUrl = '';
    await t.pumpWidget(_wrap(StoryFilmPlayer(
      key: const Key('b'),
      film: _film,
      backendFactory: () => FakeBackend(),
      onFinishedGoLesson: () {},
      onFallback: () => fb++,
    )));
    await t.pump();
    expect(fb, 2);
  });
}

void coverUrlTests() {
  StoryFilm film(String url, {String? cover}) => StoryFilm(
        id: 'x',
        title: 't',
        url: url,
        duration: const Duration(seconds: 1),
        coverUrl: cover,
      );
  test('封面地址：没写 cover 时由片子地址推出（同目录同名换 .jpg）', () {
    expect(film('en/en-u1-story-01-f547c31e-v6.mp4').effectiveCoverUrl,
        'en/en-u1-story-01-f547c31e-v6.jpg');
    expect(film('a/b.MP4').effectiveCoverUrl, 'a/b.jpg');
  });
  test('封面地址：数据里写了 cover 就用它；非 mp4 推不出', () {
    expect(film('a/b.mp4', cover: 'c/d.png').effectiveCoverUrl, 'c/d.png');
    expect(film('a/b.webm').effectiveCoverUrl, isNull);
  });
}
