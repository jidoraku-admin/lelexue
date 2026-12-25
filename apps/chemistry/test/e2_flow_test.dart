import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

final e2Questions = loadE2Fixture();

final Map<String, ProgressStorage> _storage = {};

void main() {
  setUp(() async {
    _storage['test-user'] = await unlockedStorage(UserId('test-user'));
  });

  // C-IN-109：E1–E4 选择题实验页已不再单列入口（并入课内动手玩法），
  // 原「从入口进入」的用例随入口一起去掉；判题逻辑用例保留。
  test('E2 判题：催化剂相关答案正确', () {
    expect(
      e2Questions[2].isCorrect(e2Questions[2].options.indexOf('改变反应速率')),
      isTrue,
    );
    expect(
      e2Questions[2].isCorrect(e2Questions[2].options.indexOf('提供氧气')),
      isFalse,
    );
    expect(e2Questions[3].options[e2Questions[3].answerIndex], '质量和化学性质都不变');
    expect(e2Questions[0].options[e2Questions[0].answerIndex], contains('气泡'));
  });
}
