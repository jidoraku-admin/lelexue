import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';
import 'package:shared/story_film/story_film.dart';

class _Fake implements StoryFilmBackend {
  _Fake({this.failOpen = false});
  final bool failOpen;
  final _ls = <void Function()>[];
  Uri? opened;
  bool playing = false;
  @override
  Future<void> open(Uri uri) async {
    if (failOpen) throw Exception('net');
    opened = uri;
  }

  @override
  Future<void> play() async {
    playing = true;
    for (final l in List.of(_ls)) {
      l();
    }
  }

  @override
  Future<void> pause() async {
    playing = false;
  }

  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Duration get position => Duration.zero;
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

/// 能控制位置的假后端：测本课这一段的起止（决定 0095）。
class _PosFake implements StoryFilmBackend {
  final _ls = <void Function()>[];
  Duration pos = Duration.zero;
  bool playing = false;
  final seeks = <Duration>[];
  void _n() {
    for (final l in List.of(_ls)) {
      l();
    }
  }

  /// 模拟播放走到某一时刻。
  void advance(Duration p) {
    pos = p;
    _n();
  }

  @override
  Future<void> open(Uri uri) async {}
  @override
  Future<void> play() async {
    playing = true;
    _n();
  }

  @override
  Future<void> pause() async {
    playing = false;
    _n();
  }

  @override
  Future<void> seekTo(Duration position) async {
    pos = position;
    seeks.add(position);
    _n();
  }

  @override
  Duration get position => pos;
  @override
  Duration get duration => const Duration(seconds: 300);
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

Map<String, dynamic> _lesson({
  String video = 'v/a.mp4',
  String? by = '数学对话',
  String? at = '2026-12-22T00:00:00Z',
  Map<String, dynamic>? demo,
  num? startSec,
  num? endSec,
  List<Map<String, num>>? more,
}) =>
    {
      'lessonId': 'x.l1',
      'title': '课一',
      'script': {'what': '甲', 'why': '乙', 'demo': '丙'},
      'clips': [
        {
          'lessonId': 'x.l1',
          'videoPath': video,
          'durationSec': 40,
          'reviewedBy': by,
          'reviewedAt': at,
          if (startSec != null) 'startSec': startSec,
          if (endSec != null) 'endSec': endSec,
          if (more != null) 'moreSegments': more,
        }
      ],
      if (demo != null) 'demo': demo,
    };

Widget _wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

void main() {
  setUp(() => StoryFilmConfig.baseUrl = 'https://cdn.test/');
  tearDown(() => StoryFilmConfig.baseUrl = '');

  group('数据', () {
    test('样例清单可解析，未出片则不可播放', () {
      final m = ExplainManifest.tryFromJson(explainSampleManifest)!;
      expect(m.lessons, hasLength(1));
      final l = m.lesson('sample.l1')!;
      expect(l.playableClip, isNull);
      expect(validateExplainDemo(l.demo!), isEmpty);
    });

    test('未人看通过的片不可播放', () {
      expect(ExplainLesson.tryFromJson(_lesson(by: null))!.playableClip, isNull);
      expect(ExplainLesson.tryFromJson(_lesson(at: null))!.playableClip, isNull);
      expect(ExplainLesson.tryFromJson(_lesson())!.playableClip, isNotNull);
    });

    test('起止秒数可选：没填从头放；填了解析成时长；负数或非数字当没填', () {
      final none = ExplainLesson.tryFromJson(_lesson())!.clips.single;
      expect(none.hasRange, isFalse);
      expect(none.start, isNull);
      final r = ExplainLesson.tryFromJson(_lesson(startSec: 61.5, endSec: 120))!
          .clips
          .single;
      expect(r.hasRange, isTrue);
      expect(r.start, const Duration(milliseconds: 61500));
      expect(r.end, const Duration(seconds: 120));
      final bad = ExplainLesson.tryFromJson(_lesson(startSec: -3))!.clips.single;
      expect(bad.start, isNull);
      expect(ExplainClip.secToDuration('12'), isNull);
    });

    test('坏条目与重复课被跳过，不抛错', () {
      final m = ExplainManifest.tryFromJson({
        'subject': 's',
        'lessons': [_lesson(), _lesson(), 'bad', {'lessonId': 'y'}],
      })!;
      expect(m.lessons, hasLength(1));
      expect(ExplainManifest.tryFromJson('x'), isNull);
    });
  });

  group('算式', () {
    test('四则、括号、变量', () {
      expect(evalExplainExpr('x * 10', 3), 30);
      expect(evalExplainExpr('(x + 1) * 2 - 4 / 2', 3), 6);
      expect(evalExplainExpr('-x', 2), -2);
    });
    test('不合法或除零返回 null', () {
      expect(evalExplainExpr('x +', 1), isNull);
      expect(evalExplainExpr('y', 1), isNull);
      expect(evalExplainExpr('1 / 0', 1), isNull);
      expect(evalExplainExpr('1 2', 1), isNull);
    });
  });

  group('演示校验', () {
    test('未知模板与缺字段不通过', () {
      expect(
          validateExplainDemo(
              const ExplainDemoSpec(template: 'nope', data: {})),
          isNotEmpty);
      expect(
          validateExplainDemo(const ExplainDemoSpec(
              template: ExplainTemplates.compare, data: {'a': {}})),
          isNotEmpty);
      expect(
          validateExplainDemo(const ExplainDemoSpec(
              template: ExplainTemplates.dragParam, data: {
            'label': 'a',
            'min': 5,
            'max': 1,
            'readouts': [
              {'label': 'r', 'expr': 'x'}
            ]
          })),
          isNotEmpty);
    });
  });

  group('播放器', () {
    testWidgets('缺片：显示文字讲解与演示，不创建后端', (t) async {
      var made = 0;
      final l = ExplainManifest.tryFromJson(explainSampleManifest)!.lessons[0];
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: l,
          backendFactory: () {
            made++;
            return _Fake();
          })));
      await t.pump();
      expect(made, 0);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
      expect(find.text('速度：2 米/秒'), findsOneWidget);
      expect(find.text('10 秒走的路程：20 米'), findsOneWidget);
      await t.drag(find.byKey(const Key('explainParamSlider')),
          const Offset(2000, 0));
      await t.pump();
      expect(find.text('10 秒走的路程：100 米'), findsOneWidget);
    });

    testWidgets('有已人看的片：打开但不自动播放，可播放', (t) async {
      final b = _Fake();
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: ExplainLesson.tryFromJson(_lesson())!,
          backendFactory: () => b)));
      await t.pump();
      expect(b.opened.toString(), 'https://cdn.test/v/a.mp4');
      expect(b.playing, isFalse);
      expect(find.byKey(const Key('explainTextFallback')), findsNothing);
      await t.tap(find.text('播放'));
      await t.pump();
      expect(b.playing, isTrue);
    });

    testWidgets('本课一段：打开定位到起点不自动播，播到止点自动暂停，重看回起点', (t) async {
      final b = _PosFake();
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson:
              ExplainLesson.tryFromJson(_lesson(startSec: 60, endSec: 90))!,
          backendFactory: () => b)));
      await t.pump();
      expect(b.pos, const Duration(seconds: 60));
      expect(b.playing, isFalse);
      await t.tap(find.text('播放'));
      await t.pump();
      expect(b.playing, isTrue);
      b.advance(const Duration(seconds: 89));
      await t.pump();
      expect(b.playing, isTrue);
      b.advance(const Duration(seconds: 90));
      await t.pump();
      expect(b.playing, isFalse, reason: '到本课止点自动暂停');
      await t.tap(find.text('重看'));
      await t.pump();
      expect(b.pos, const Duration(seconds: 60));
      expect(b.playing, isTrue);
    });

    testWidgets('本课一段：「看整部」从头放整部，「只看本课」回到本段', (t) async {
      final b = _PosFake();
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson:
              ExplainLesson.tryFromJson(_lesson(startSec: 60, endSec: 90))!,
          backendFactory: () => b)));
      await t.pump();
      await t.tap(find.byKey(const Key('explainWholeFilm')));
      await t.pump();
      expect(b.pos, Duration.zero);
      expect(b.playing, isTrue);
      b.advance(const Duration(seconds: 95));
      await t.pump();
      expect(b.playing, isTrue, reason: '看整部时过了本课止点也不停');
      await t.tap(find.byKey(const Key('explainLessonPart')));
      await t.pump();
      expect(b.playing, isFalse);
      expect(b.pos, const Duration(seconds: 60));
    });

    test('moreSegments：可选，写错的段被忽略，没写就是空', () {
      expect(ExplainLesson.tryFromJson(_lesson())!.clips.single.more, isEmpty);
      final c = ExplainLesson.tryFromJson(_lesson(
        startSec: 0,
        endSec: 70,
        more: [
          {'startSec': 100, 'endSec': 140},
          {'startSec': 150, 'endSec': 120}, // 止点早于起点：忽略
        ],
      ))!.clips.single;
      expect(c.more.length, 1);
      expect(c.more.single.start, const Duration(seconds: 100));
      expect(c.more.single.end, const Duration(seconds: 140));
    });

    testWidgets('多段：第一段放完自动跳到第二段接着放，第二段放完才暂停', (t) async {
      final b = _PosFake();
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: ExplainLesson.tryFromJson(_lesson(
            startSec: 0,
            endSec: 70,
            more: [
              {'startSec': 100, 'endSec': 140}
            ],
          ))!,
          backendFactory: () => b)));
      await t.pump();
      expect(find.byKey(const Key('explainSegmentLabel')), findsOneWidget);
      expect(find.text('第 1 段 / 共 2 段'), findsOneWidget);
      await t.tap(find.text('播放'));
      await t.pump();
      b.advance(const Duration(seconds: 70));
      await t.pump();
      expect(b.pos, const Duration(seconds: 100), reason: '自动接第二段');
      expect(b.playing, isTrue);
      expect(find.text('第 2 段 / 共 2 段'), findsOneWidget);
      b.advance(const Duration(seconds: 140));
      await t.pump();
      expect(b.playing, isFalse);
      await t.tap(find.text('重看'));
      await t.pump();
      expect(b.pos, Duration.zero);
      expect(find.text('第 1 段 / 共 2 段'), findsOneWidget);
    });

    testWidgets('没填起止：不出「看整部」，从头放', (t) async {
      final b = _PosFake();
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: ExplainLesson.tryFromJson(_lesson())!,
          backendFactory: () => b)));
      await t.pump();
      expect(b.seeks, isEmpty);
      expect(find.byKey(const Key('explainWholeFilm')), findsNothing);
    });

    testWidgets('打开失败：退回文字讲解', (t) async {
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: ExplainLesson.tryFromJson(_lesson())!,
          backendFactory: () => _Fake(failOpen: true))));
      await t.pump();
      await t.pump();
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
      expect(find.text('乙'), findsOneWidget);
    });

    testWidgets('地址无法解析：退回文字讲解', (t) async {
      StoryFilmConfig.baseUrl = '';
      await t.pumpWidget(_wrap(ExplainPlayer(
          lesson: ExplainLesson.tryFromJson(_lesson())!,
          backendFactory: () => _Fake())));
      await t.pump();
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });

    testWidgets('分步与对比模板', (t) async {
      await t.pumpWidget(_wrap(Column(children: const [
        ExplainDemoView(
            spec: ExplainDemoSpec(template: ExplainTemplates.stepThrough, data: {
          'steps': [
            {'title': '一', 'text': 'a'},
            {'title': '二', 'text': 'b'},
          ]
        })),
        ExplainDemoView(
            spec: ExplainDemoSpec(template: ExplainTemplates.compare, data: {
          'a': {'label': '甲', 'text': '说甲'},
          'b': {'label': '乙', 'text': '说乙'},
        })),
      ])));
      expect(find.text('一'), findsOneWidget);
      await t.tap(find.text('下一步'));
      await t.pump();
      expect(find.text('二'), findsOneWidget);
      expect(find.text('说甲'), findsOneWidget);
      await t.tap(find.text('乙'));
      await t.pump();
      expect(find.text('说乙'), findsOneWidget);
    });

    testWidgets('分步模板按钮文字可改（嵌在带上一屏/下一屏的页里避免叠在一起点错）', (t) async {
      await t.pumpWidget(_wrap(const ExplainDemoView(
          stepPrevLabel: '上一小步',
          stepNextLabel: '下一小步',
          spec: ExplainDemoSpec(template: ExplainTemplates.stepThrough, data: {
            'steps': [
              {'title': '一', 'text': 'a'},
              {'title': '二', 'text': 'b'},
            ]
          }))));
      expect(find.text('上一步'), findsNothing);
      expect(find.text('下一步'), findsNothing);
      await t.tap(find.text('下一小步'));
      await t.pump();
      expect(find.text('二'), findsOneWidget);
    });

    group('tap_choices（S-76-n）', () {
      const spec = ExplainDemoSpec(template: ExplainTemplates.tapChoices, data: {
        'prompt': '植物需要什么？',
        'choices': [
          {'label': 'water', 'correct': true, 'note': '水是必需的。'},
          {'label': 'stone', 'note': '石头不行。'},
        ]
      });

      test('校验：数据合法通过，缺正确项或少于两项报错，且在 all 里', () {
        expect(ExplainTemplates.all, contains(ExplainTemplates.tapChoices));
        expect(validateExplainDemo(spec), isEmpty);
        expect(
            validateExplainDemo(const ExplainDemoSpec(
                template: ExplainTemplates.tapChoices, data: {
              'prompt': 'p',
              'choices': [
                {'label': 'a'},
                {'label': 'b'}
              ]
            })),
            isNotEmpty);
        expect(
            validateExplainDemo(const ExplainDemoSpec(
                template: ExplainTemplates.tapChoices,
                data: {'prompt': 'p', 'choices': []})),
            isNotEmpty);
      });

      testWidgets('做对前无「下一步」，做对后有，点击触发回调（390×844，触控区≥48）', (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var next = 0, correct = 0;
        await t.pumpWidget(_wrap(ExplainDemoView(
            spec: spec, onNext: () => next++, onCorrect: () => correct++)));
        expect(find.byKey(const Key('explainTapNext')), findsNothing);
        await t.tap(find.byKey(const Key('explainTapChoice1')));
        await t.pump();
        expect(find.byKey(const Key('explainTapNext')), findsNothing);
        await t.tap(find.byKey(const Key('explainTapChoice0')));
        await t.pump();
        expect(correct, 1);
        expect(find.byKey(const Key('explainTapDone')), findsNothing);
        final f = find.byKey(const Key('explainTapNext'));
        expect(f, findsOneWidget);
        expect(t.getSize(f).height, greaterThanOrEqualTo(48));
        await t.tap(f);
        expect(next, 1);
      });

      testWidgets('播放器：做对后「下一步」代替「学会了」，点了等同学会了', (t) async {
        var done = 0;
        final l = ExplainLesson.tryFromJson(_lesson(
            by: null, demo: {'template': 'tap_choices', 'data': spec.data}))!;
        await t.pumpWidget(_wrap(ExplainPlayer(
            lesson: l, backendFactory: () => _Fake(), onDone: () => done++)));
        await t.pump();
        expect(find.text('学会了'), findsOneWidget);
        expect(find.byKey(const Key('explainTapNext')), findsNothing);
        await t.tap(find.byKey(const Key('explainTapChoice0')));
        await t.pump();
        expect(find.text('学会了'), findsNothing);
        await t.ensureVisible(find.byKey(const Key('explainTapNext')));
        await t.tap(find.byKey(const Key('explainTapNext')));
        expect(done, 1);
      });

      for (final w in [360.0, 390.0]) {
        testWidgets('点错再点对（宽 $w，触控区不小于 48）', (t) async {
          t.view.physicalSize = Size(w, 800);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(_wrap(const ExplainDemoView(spec: spec)));
          expect(find.byKey(const Key('explainTapFeedback')), findsNothing);
          for (final k in ['explainTapChoice0', 'explainTapChoice1']) {
            final sz = t.getSize(find.byKey(Key(k)));
            expect(sz.height, greaterThanOrEqualTo(48));
            expect(sz.width, greaterThanOrEqualTo(48));
          }
          await t.tap(find.byKey(const Key('explainTapChoice1')));
          await t.pump();
          expect(find.textContaining('再想想'), findsOneWidget);
          expect(find.byKey(const Key('explainTapDone')), findsNothing);
          await t.tap(find.byKey(const Key('explainTapChoice0')));
          await t.pump();
          expect(find.textContaining('答对了'), findsOneWidget);
          expect(find.byKey(const Key('explainTapDone')), findsOneWidget);
        });
      }
    });
  });
}
