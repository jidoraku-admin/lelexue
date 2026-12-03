import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/analytics_recorder.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/analytics.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/remediation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryQueue implements AnalyticsQueueStore {
  List<String> lines = [];

  @override
  Future<List<String>> read() async => List<String>.from(lines);

  @override
  Future<void> write(List<String> next) async => lines = next;
}

class _BrokenQueue implements AnalyticsQueueStore {
  @override
  Future<List<String>> read() async => throw StateError('disk full');

  @override
  Future<void> write(List<String> lines) async => throw StateError('disk full');
}

final _at = DateTime.utc(2026, 12, 3, 9, 30);

void main() {
  group('事件定义', () {
    test('线上名称互不相同', () {
      final names = AnalyticsEventType.values.map((t) => t.wireName).toSet();
      expect(names.length, AnalyticsEventType.values.length);
    });

    test('属性白名单之外的键被拒绝（不记录姓名等个人信息）', () {
      expect(
        () => AnalyticsEvent(
          type: AnalyticsEventType.login,
          occurredAt: _at,
          props: {'studentName': '小明'},
        ),
        throwsArgumentError,
      );
    });

    test('JSON 往返一致', () {
      final event = AnalyticsEvent(
        type: AnalyticsEventType.acceptanceSubmit,
        occurredAt: _at,
        unitCode: 'Unit 1',
        props: {'passed': true, 'correct': 9, 'total': 10},
      );
      final back = AnalyticsEvent.fromJson(event.toJson());
      expect(back.type, AnalyticsEventType.acceptanceSubmit);
      expect(back.occurredAt, _at);
      expect(back.unitCode, 'Unit 1');
      expect(back.props, {'passed': true, 'correct': 9, 'total': 10});
    });

    test('登录事件不带单元代码', () {
      final event = AnalyticsEvent(
        type: AnalyticsEventType.login,
        occurredAt: _at,
      );
      expect(event.toJson().containsKey('unitCode'), isFalse);
    });
  });

  group('记录器', () {
    test('按顺序写入待发布队列，时间来自注入的时钟', () async {
      final queue = _MemoryQueue();
      final recorder = AnalyticsRecorder(store: queue, clock: () => _at);
      await recorder.track(AnalyticsEventType.login);
      await recorder.track(
        AnalyticsEventType.practiceSubmit,
        unitCode: 'Unit 1',
        props: {'levelId': 'l1', 'questions': 5, 'correct': 4},
      );
      final pending = await recorder.pending();
      expect(pending.map((e) => e.type), [
        AnalyticsEventType.login,
        AnalyticsEventType.practiceSubmit,
      ]);
      expect(pending.last.props['correct'], 4);
      expect(pending.first.occurredAt, _at);
    });

    test('队列超过上限时丢弃最早的事件', () async {
      final queue = _MemoryQueue();
      final recorder = AnalyticsRecorder(store: queue, clock: () => _at);
      for (var i = 0; i < analyticsQueueLimit + 3; i++) {
        await recorder.track(AnalyticsEventType.login);
      }
      expect(queue.lines.length, analyticsQueueLimit);
    });

    test('存储故障时 track 不抛错，不影响学习流程', () async {
      final recorder = AnalyticsRecorder(
        store: _BrokenQueue(),
        clock: () => _at,
      );
      await expectLater(recorder.track(AnalyticsEventType.login), completes);
    });
  });

  testWidgets('补救练习完成后记录一条验收补救事件', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final queue = _MemoryQueue();
    final previous = AnalyticsRecorder.instance;
    AnalyticsRecorder.instance = AnalyticsRecorder(
      store: queue,
      clock: () => _at,
    );
    addTearDown(() => AnalyticsRecorder.instance = previous);

    final q = Question(
      id: 'w1',
      prompt: 'p',
      options: const ['a', 'b'],
      answer: 0,
      explanation: '',
      knowledgePointId: 'k1',
    );
    final unit = Unit(
      code: 'Unit 1',
      title: 'Unit 1',
      scenario: '',
      characters: const [],
      words: const [],
      levels: [
        Level(
          id: 'l1',
          stage: Stage.word,
          title: 'l1',
          questions: [q],
          passRate: 0.8,
        ),
      ],
      validation: 'passed',
      knowledgePoints: const [],
    );
    final progress = Progress()..startAcceptanceRemediation(['w1']);
    await tester.pumpWidget(
      MaterialApp(
        home: RemediationPage(
          unit: unit,
          progress: progress,
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('remediation-option-0')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('remediation-next')));
    await tester.pumpAndSettle();

    final pending = await AnalyticsRecorder.instance.pending();
    expect(pending.length, 1);
    expect(pending.single.type, AnalyticsEventType.remediationComplete);
    expect(pending.single.unitCode, 'Unit 1');
    expect(pending.single.props, {'source': 'acceptance', 'questions': 1});
  });
}
