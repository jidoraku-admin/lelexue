import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/read_along_consent_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('默认未授权；非家长身份不能开启', () async {
    final s = ReadAlongConsentStore();
    expect(await s.isGranted('stu1'), isFalse);
    expect(await s.grantByGuardian('stu1', guardianLoggedIn: false), isFalse);
    expect(await s.isGranted('stu1'), isFalse);
    expect(await s.sourceFor(() => 'stu1').hasGuardianConsent(), isFalse);
  });

  test('家长授权后按学生记录，可关闭，只存时间', () async {
    final s = ReadAlongConsentStore();
    expect(await s.grantByGuardian('stu1', guardianLoggedIn: true), isTrue);
    expect(await s.isGranted('stu1'), isTrue);
    expect(await s.isGranted('stu2'), isFalse);
    expect(await s.sourceFor(() => 'stu1').hasGuardianConsent(), isTrue);
    expect(await s.sourceFor(() => null).hasGuardianConsent(), isFalse);
    await s.revoke('stu1');
    expect(await s.isGranted('stu1'), isFalse);
  });
}
