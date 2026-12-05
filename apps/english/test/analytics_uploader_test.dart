import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/analytics_recorder.dart';
import 'package:lelexue_english/data/analytics_uploader.dart';
import 'package:lelexue_english/domain/analytics.dart';
import 'package:lelexue_english/domain/analytics_upload.dart';

class _MemoryQueue implements AnalyticsQueueStore {
  List<String> lines = [];
  @override
  Future<List<String>> read() async => List<String>.from(lines);
  @override
  Future<void> write(List<String> next) async => lines = next;
}

class _FakeTransport implements AnalyticsTransport {
  _FakeTransport(this.script);
  final List<Object> script; // UploadOutcome 或要抛出的错误
  final sent = <Map<String, Object?>>[];
  @override
  Future<UploadOutcome> send(Map<String, Object?> payload) async {
    sent.add(payload);
    final next = script.isEmpty ? UploadOutcome.accepted : script.removeAt(0);
    if (next is UploadOutcome) return next;
    throw next;
  }
}

final _at = DateTime.utc(2026, 12, 5, 9);

AnalyticsEvent _event(int total) => AnalyticsEvent(
  type: AnalyticsEventType.practiceSubmit,
  occurredAt: _at,
  unitCode: 'Unit 1',
  props: {'total': total},
);

Future<(AnalyticsRecorder, _MemoryQueue)> _recorderWith(int n) async {
  final q = _MemoryQueue();
  final r = AnalyticsRecorder(store: q, clock: () => _at);
  for (var i = 0; i < n; i++) {
    await r.track(
      AnalyticsEventType.practiceSubmit,
      unitCode: 'Unit 1',
      props: {'total': i},
    );
  }
  return (r, q);
}

void main() {
  group('eventId 与载荷', () {
    test('同一用户同一事件得到同一个 eventId，换用户或内容则不同', () {
      final a = analyticsEventId('u1', _event(1));
      expect(analyticsEventId('u1', _event(1)), a);
      expect(analyticsEventId('u2', _event(1)), isNot(a));
      expect(analyticsEventId('u1', _event(2)), isNot(a));
      expect(a.length, lessThanOrEqualTo(analyticsEventIdMaxLength));
    });

    test('userId 过长时报错，不静默截断', () {
      expect(() => analyticsEventId('x' * 60, _event(1)), throwsArgumentError);
    });

    test('载荷带 eventId、userId、subject，并保留事件字段', () {
      final p = analyticsPayload('u1', _event(3));
      expect(p['userId'], 'u1');
      expect(p['subject'], 'english');
      expect(p['type'], 'practice_submit');
      expect(p['unitCode'], 'Unit 1');
      expect(p['eventId'], startsWith('en-u1-'));
    });
  });

  group('上报', () {
    test('全部成功后清空队列', () async {
      final (r, q) = await _recorderWith(3);
      final t = _FakeTransport([]);
      final rep = await AnalyticsUploader(
        transport: t,
        recorder: r,
      ).flush('u1');
      expect(rep.sent, 3);
      expect(rep.kept, 0);
      expect(q.lines, isEmpty);
      expect(t.sent.length, 3);
    });

    test('重复视同成功，永久拒绝也移出队列', () async {
      final (r, q) = await _recorderWith(3);
      final t = _FakeTransport([
        UploadOutcome.duplicate,
        UploadOutcome.rejected,
      ]);
      final rep = await AnalyticsUploader(
        transport: t,
        recorder: r,
      ).flush('u1');
      expect((rep.sent, rep.rejected, rep.kept), (2, 1, 0));
      expect(q.lines, isEmpty);
    });

    test('遇到暂时失败就停下，之后的事件保持顺序留在队列', () async {
      final (r, q) = await _recorderWith(4);
      final t = _FakeTransport([UploadOutcome.accepted, UploadOutcome.retry]);
      final rep = await AnalyticsUploader(
        transport: t,
        recorder: r,
      ).flush('u1');
      expect((rep.sent, rep.kept), (1, 3));
      expect(q.lines.length, 3);
      expect(t.sent.length, 2);
      final left = await r.pending();
      expect(left.first.props['total'], 1);
    });

    test('传输抛错按暂时失败处理，不抛出', () async {
      final (r, q) = await _recorderWith(2);
      final t = _FakeTransport([StateError('offline')]);
      final rep = await AnalyticsUploader(
        transport: t,
        recorder: r,
      ).flush('u1');
      expect(rep.kept, 2);
      expect(q.lines.length, 2);
    });

    test('未登录时不上报，事件留在本地', () async {
      final (r, q) = await _recorderWith(2);
      final t = _FakeTransport([]);
      final rep = await AnalyticsUploader(
        transport: t,
        recorder: r,
      ).flush(null);
      expect(rep.kept, 2);
      expect(t.sent, isEmpty);
      expect(q.lines.length, 2);
    });

    test('上报期间新写入的事件不会被误删', () async {
      final (r, q) = await _recorderWith(2);
      final t = _FakeTransport([]);
      final up = AnalyticsUploader(transport: t, recorder: r);
      final f = up.flush('u1');
      await r.track(AnalyticsEventType.login);
      await f;
      final left = await r.pending();
      expect(left.map((e) => e.type), [AnalyticsEventType.login]);
      expect(q.lines.length, 1);
    });
  });
}
