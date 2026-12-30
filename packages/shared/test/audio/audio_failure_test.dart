import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/audio/audio_failure.dart';

void main() {
  setUp(AudioFailureReporter.resetForTest);

  test('report 写入失败记录并累计数量', () {
    AudioFailureReporter.report('慢读 Hello!', 'boom');
    expect(AudioFailureReporter.failures, hasLength(1));
    expect(AudioFailureReporter.failures.single,
        contains('[audio-fail] 慢读 Hello!'));
    expect(AudioFailureReporter.failures.single, contains('boom'));
    expect(AudioFailureReporter.count.value, 1);
  });

  testWidgets('入口挂了 messengerKey 时给学生一句提示', (tester) async {
    await tester.pumpWidget(MaterialApp(
      scaffoldMessengerKey: AudioFailureReporter.messengerKey,
      home: const Scaffold(body: SizedBox()),
    ));
    AudioFailureReporter.report('x');
    await tester.pump();
    expect(find.text(AudioFailureReporter.hint), findsOneWidget);
  });
}
