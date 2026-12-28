import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/stage.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

/// S-81-n：SubjectModule.build 把 renewToken 传给 staged 与 volume 入口，且调用会被转发。
void main() {
  final uid = UserId('u1');

  test('stagedEntry 收到 renewToken 并可被调用', () async {
    Future<String?> Function(String?)? got;
    final m = SubjectModule(
      code: SubjectCode.math,
      displayName: '数学',
      stagedEntry: ({
        required UserId userId,
        required SubjectCode subject,
        required VoidCallback onExit,
        Stage? stage,
        String? Function()? sessionToken,
        Future<String?> Function(String? failed)? renewToken,
      }) {
        got = renewToken;
        return const SizedBox();
      },
    );
    final calls = <String?>[];
    m.build(
      userId: uid,
      onExit: () {},
      renewToken: (f) async {
        calls.add(f);
        return 'new';
      },
    );
    expect(got, isNotNull);
    expect(await got!('old'), 'new');
    expect(calls, ['old']);
  });

  test('volumeEntry 收到 renewToken', () async {
    Future<String?> Function(String?)? got;
    final m = SubjectModule(
      code: SubjectCode.chinese,
      displayName: '语文',
      volumeEntry: ({
        required UserId userId,
        required SubjectCode subject,
        required VoidCallback onExit,
        Stage? stage,
        String? Function()? sessionToken,
        Future<String?> Function(String? failed)? renewToken,
        String? edition,
        String? volume,
      }) {
        got = renewToken;
        return const SizedBox();
      },
    );
    m.build(
      userId: uid,
      onExit: () {},
      edition: 'e',
      volume: 'v',
      renewToken: (f) async => 'n2',
    );
    expect(await got!('x'), 'n2');
  });

  test('五科登记项都有入口', () {
    for (final m in subjectRegistry) {
      expect(m.hasEntry, isTrue);
    }
  });
}
