import 'package:test/test.dart';
import 'package:shared/consent/collection_gate.dart';

void main() {
  test('撤回 personal-info 后清空队列、拒收并不再上传', () {
    final gate = CollectionGate();
    final q = TelemetryQueue(gate);
    expect(q.enqueue({'e': 1}), isTrue);
    expect(q.enqueue({'e': 2}), isTrue);
    gate.withdraw(ConsentPurpose.personalInfo);
    expect(gate.offlineMode, isTrue);
    expect(q.length, 0);
    expect(q.enqueue({'e': 3}), isFalse);
    expect(q.drain(), isEmpty);
  });

  test('撤回 push 不影响埋点，只关闭通知', () {
    final gate = CollectionGate();
    final q = TelemetryQueue(gate);
    gate.withdraw(ConsentPurpose.push);
    expect(gate.canPush, isFalse);
    expect(gate.canCollect, isTrue);
    expect(q.enqueue({'e': 1}), isTrue);
  });

  test('服务端 consent_withdrawn 触发撤回，其他错误码忽略', () {
    final gate = CollectionGate();
    expect(gate.handleServerError('other', ConsentPurpose.personalInfo), isFalse);
    expect(gate.offlineMode, isFalse);
    expect(gate.handleServerError('consent_withdrawn', ConsentPurpose.personalInfo), isTrue);
    expect(gate.offlineMode, isTrue);
  });

  test('重新同意后恢复收集，旧队列不恢复', () {
    final gate = CollectionGate();
    final q = TelemetryQueue(gate);
    q.enqueue({'e': 1});
    gate.withdraw(ConsentPurpose.personalInfo);
    gate.regrant(ConsentPurpose.personalInfo);
    expect(q.length, 0);
    expect(q.enqueue({'e': 2}), isTrue);
    expect(ConsentPurpose.personalInfo.wire, 'personal-info');
  });
}
