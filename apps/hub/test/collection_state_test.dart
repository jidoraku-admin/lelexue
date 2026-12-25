import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/collection_state.dart';
import 'package:shared/consent/collection_gate.dart';

void main() {
  test('服务端返回 consent_withdrawn 后进入离线模式并清空埋点队列', () {
    final c = HubCollection();
    expect(c.telemetry.enqueue({'e': 'answer'}), isTrue);
    expect(c.telemetry.length, 1);
    expect(c.handleServerError('consent_withdrawn', ConsentPurpose.personalInfo), isTrue);
    expect(c.offlineMode, isTrue);
    expect(c.telemetry.length, 0);
    expect(c.telemetry.enqueue({'e': 'answer'}), isFalse);
    expect(c.telemetry.drain(), isEmpty);
  });

  test('撤回 push 不影响学习数据收集，只停止通知', () {
    final c = HubCollection();
    c.handleServerError('consent_withdrawn', ConsentPurpose.push);
    expect(c.gate.canPush, isFalse);
    expect(c.offlineMode, isFalse);
  });

  test('其他错误码不触发撤回；换会话后恢复', () {
    final c = HubCollection();
    expect(c.handleServerError('network', ConsentPurpose.personalInfo), isFalse);
    c.handleServerError('consent_withdrawn', ConsentPurpose.personalInfo);
    c.resetForNewSession();
    expect(c.offlineMode, isFalse);
  });

  test('AuthException 对 consent_withdrawn 有明确文字', () {
    expect(const AuthException('consent_withdrawn').message, contains('撤回'));
  });
}
