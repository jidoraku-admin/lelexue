import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';
import 'package:shared/story_film/story_film_view.dart';

/// 带画面的假后端：buildView 给出一个带 key 的盒子，位置可控。
class _ViewFake implements StoryFilmBackend, StoryFilmViewProvider {
  final _ls = <void Function()>[];
  Duration pos = Duration.zero;
  bool playing = false;

  void advance(Duration p) {
    pos = p;
    for (final l in List.of(_ls)) {
      l();
    }
  }

  @override
  Widget buildView() => const SizedBox(key: Key('fakeVideoView'));
  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> seekTo(Duration position) async => pos = position;
  @override
  Duration get position => pos;
  @override
  Duration get duration => const Duration(seconds: 40);
  @override
  bool get isPlaying => playing;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) => _ls.add(l);
  @override
  void removeListener(void Function() l) => _ls.remove(l);
  @override
  Future<void> dispose() async {}
}

/// 打开就失败的后端。
class _FailOpen extends _ViewFake {
  @override
  Future<void> open(Uri uri) async => throw StateError('no');
}

/// 没有画面能力的后端：保持原样，不出画面。
class _Plain implements StoryFilmBackend {
  final _inner = _ViewFake();
  @override
  Future<void> open(Uri uri) => _inner.open(uri);
  @override
  Future<void> play() => _inner.play();
  @override
  Future<void> pause() => _inner.pause();
  @override
  Future<void> seekTo(Duration position) => _inner.seekTo(position);
  @override
  Duration get position => _inner.position;
  @override
  Duration get duration => _inner.duration;
  @override
  bool get isPlaying => _inner.isPlaying;
  @override
  bool get isFinished => false;
  @override
  void addListener(void Function() l) => _inner.addListener(l);
  @override
  void removeListener(void Function() l) => _inner.removeListener(l);
  @override
  Future<void> dispose() async {}
}

ExplainLesson _lesson({bool subtitles = true}) => ExplainLesson.tryFromJson({
      'lessonId': 'x.l1',
      'title': '课一',
      'script': {'what': '甲', 'why': '乙', 'demo': '丙'},
      'clips': [
        {
          'lessonId': 'x.l1',
          'videoPath': 'v/a.mp4',
          'durationSec': 40,
          'reviewedBy': '数学对话',
          'reviewedAt': '2026-12-22T00:00:00Z',
          if (subtitles)
            'subtitles': [
              {'startMs': 0, 'endMs': 2000, 'text': '第一句'},
              {'startMs': 2000, 'endMs': 5000, 'text': '第二句'},
            ],
        }
      ],
    })!;

Widget _wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

void main() {
  setUp(() => StoryFilmConfig.baseUrl = 'https://cdn.test/');
  tearDown(() => StoryFilmConfig.baseUrl = '');

  test('字幕解析：按时间排序，坏条目跳过', () {
    final l = ExplainLesson.tryFromJson({
      'lessonId': 'a',
      'title': 't',
      'script': {'what': '甲', 'why': '乙', 'demo': '丙'},
      'clips': [
        {
          'lessonId': 'a',
          'subtitles': [
            {'startMs': 3000, 'endMs': 4000, 'text': 'B'},
            {'startMs': 0, 'endMs': 1000, 'text': 'A'},
            {'startMs': 'x', 'endMs': 1, 'text': 'bad'},
          ]
        }
      ]
    })!;
    final c = l.clips.single;
    expect(c.subtitles.map((e) => e.text), ['A', 'B']);
    expect(c.subtitleAt(const Duration(milliseconds: 3500)), 'B');
    expect(c.subtitleAt(const Duration(milliseconds: 2000)), isNull);
  });

  testWidgets('后端有画面：画面出现在进度条上方', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(
        _wrap(ExplainPlayer(lesson: _lesson(), backendFactory: () => b)));
    await t.pump();
    expect(find.byKey(const Key('fakeVideoView')), findsOneWidget);
    final viewY = t.getTopLeft(find.byKey(const Key('explainVideoView'))).dy;
    final seekY = t.getTopLeft(find.byKey(const Key('explainSeek'))).dy;
    expect(viewY, lessThan(seekY));
    final sz = t.getSize(find.byKey(const Key('explainVideoView')));
    expect((sz.width / sz.height - 16 / 9).abs(), lessThan(0.01));
  });

  testWidgets('封面：同目录同名 jpg 出现在封面层；非 mp4 没有封面图', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(
        _wrap(ExplainPlayer(lesson: _lesson(), backendFactory: () => b)));
    await t.pump();
    final clip = _lesson().playableClip!;
    expect(
        clip.coverPath, clip.videoPath.replaceAll(RegExp(r'\.mp4$'), '.jpg'));
    expect(find.byKey(const Key('explainVideoCoverImage')), findsOneWidget);
    // 点击后封面（含图）一起撤掉
    await t.tap(find.byKey(const Key('explainVideoCover')));
    await t.pump();
    expect(find.byKey(const Key('explainVideoCoverImage')), findsNothing);
  });

  testWidgets('coverBuilder：给了就用它做封面，不再用同名 jpg', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(_wrap(ExplainPlayer(
        lesson: _lesson(),
        coverBuilder: (_) => const SizedBox(key: Key('my-cover')),
        backendFactory: () => b)));
    await t.pump();
    expect(find.byKey(const Key('my-cover')), findsOneWidget);
    expect(find.byKey(const Key('explainVideoCoverImage')), findsNothing);
  });

  testWidgets('没播放过：盖封面与「点这里开始看」，点后开始播放并撤掉封面', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(
        _wrap(ExplainPlayer(lesson: _lesson(), backendFactory: () => b)));
    await t.pump();
    expect(find.byKey(const Key('explainVideoCover')), findsOneWidget);
    expect(find.text('点这里开始看'), findsOneWidget);
    await t.tap(find.byKey(const Key('explainVideoCover')));
    await t.pump();
    expect(b.playing, isTrue);
    expect(find.byKey(const Key('explainVideoCover')), findsNothing);
  });

  testWidgets('封面提示在画面底部居中、深色底衬，不压画面中央', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(
        _wrap(ExplainPlayer(lesson: _lesson(), backendFactory: () => b)));
    await t.pump();
    final cover = t.getRect(find.byKey(const Key('explainVideoCover')));
    final hint = t.getRect(find.byKey(const Key('explainVideoCoverHint')));
    expect(hint.center.dx, closeTo(cover.center.dx, 1));
    expect(hint.top, greaterThan(cover.center.dy)); // 全在画面下半部分
    expect(hint.bottom, lessThanOrEqualTo(cover.bottom));
    final box =
        t.widget<Container>(find.byKey(const Key('explainVideoCoverHint')));
    final deco = box.decoration! as BoxDecoration;
    expect(deco.color!.a, inInclusiveRange(0.5, 0.9)); // 半透明深色
    expect(deco.borderRadius, isNotNull);
    final text = t.widget<Text>(find.text('点这里开始看'));
    expect(text.style!.color, Colors.white);
  });

  testWidgets('加载中有提示；打开失败有提示，点「重试」重新打开', (t) async {
    var n = 0;
    final failing = _FailOpen();
    await t.pumpWidget(_wrap(ExplainPlayer(
        lesson: _lesson(),
        backendFactory: () {
          n++;
          return n == 1 ? failing : _ViewFake();
        })));
    expect(find.byKey(const Key('explainLoading')), findsOneWidget);
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('explainOpenFailed')), findsOneWidget);
    await t.tap(find.byKey(const Key('explainRetry')));
    await t.pump();
    await t.pump();
    expect(n, 2);
    expect(find.byKey(const Key('explainOpenFailed')), findsNothing);
    expect(find.byKey(const Key('explainVideoCover')), findsOneWidget);
  });

  testWidgets('后端没有画面能力：保持原样，不出画面', (t) async {
    await t.pumpWidget(_wrap(
        ExplainPlayer(lesson: _lesson(), backendFactory: () => _Plain())));
    await t.pump();
    expect(find.byKey(const Key('explainVideoView')), findsNothing);
    expect(find.byKey(const Key('explainSeek')), findsOneWidget);
  });

  testWidgets('字幕：默认不叠加，点「显示字幕」后随进度变化，可隐藏', (t) async {
    final b = _ViewFake();
    await t.pumpWidget(
        _wrap(ExplainPlayer(lesson: _lesson(), backendFactory: () => b)));
    await t.pump();
    expect(find.byKey(const Key('explainSubtitle')), findsNothing);
    await t.tap(find.byKey(const Key('explainSubtitleToggle')));
    await t.pump();
    b.advance(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('第一句'), findsOneWidget);
    b.advance(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('第二句'), findsOneWidget);
    expect(find.text('第一句'), findsNothing);
    b.advance(const Duration(seconds: 10));
    await t.pump();
    expect(find.text('第二句'), findsNothing); // 无字幕时刻为空
    await t.tap(find.byKey(const Key('explainSubtitleToggle')));
    await t.pump();
    expect(find.byKey(const Key('explainSubtitle')), findsNothing);
  });

  testWidgets('没有字幕数据：不显示字幕开关', (t) async {
    await t.pumpWidget(_wrap(ExplainPlayer(
        lesson: _lesson(subtitles: false), backendFactory: () => _ViewFake())));
    await t.pump();
    expect(find.byKey(const Key('explainSubtitleToggle')), findsNothing);
    expect(find.byKey(const Key('explainSubtitle')), findsNothing);
  });

  testWidgets('360×640：画面、字幕打开时「播放」「重看」按钮仍在屏幕内', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final b = _ViewFake();
    await t.pumpWidget(_wrap(ExplainPlayer(
        lesson: _lesson(), backendFactory: () => b, onDone: () {})));
    await t.pump();
    await t.tap(find.byKey(const Key('explainSubtitleToggle')));
    await t.pump();
    for (final label in ['播放', '重看']) {
      final r = t.getRect(find.text(label));
      expect(r.bottom, lessThanOrEqualTo(640), reason: label);
      expect(r.top, greaterThanOrEqualTo(0), reason: label);
    }
    await t.tap(find.text('播放'));
    await t.pump();
    expect(b.playing, isTrue);
  });
}
