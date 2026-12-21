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

Map<String, dynamic> _lesson({
  String video = 'v/a.mp4',
  String? by = '数学对话',
  String? at = '2026-12-22T00:00:00Z',
  Map<String, dynamic>? demo,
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
  });
}
