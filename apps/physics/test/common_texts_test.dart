import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/common_texts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('数据文件含关卡读取失败文案', () async {
    final s = await loadCommonText('levelLoadFailed');
    expect(s, isNotEmpty);
  });

  test('数据文件含题目读取失败文案', () async {
    expect(await loadCommonText('questionLoadFailed'), isNotEmpty);
  });

  test('休息提示与跳过文案可从数据读取', () async {
    for (final k in ['restReminder', 'restReminderDismiss', 'conceptSkip']) {
      expect(await loadCommonText(k), isNotEmpty);
    }
  });

  test('缺键与坏格式抛 FormatException', () {
    expect(
      () => parseCommonText('{"texts":{}}', 'levelLoadFailed'),
      throwsFormatException,
    );
    expect(
      () => parseCommonText('x', 'levelLoadFailed'),
      throwsFormatException,
    );
  });

  test('演示文案含占位符', () {
    final t = parseCommonTexts(
      File('assets/pep/g8a/data/common-ui.json').readAsStringSync(),
    );
    expect(t['learnSimError'], isNotEmpty);
    expect(t['learnSimHint'], contains('{condition}'));
    expect(t['learnSimReadout'], contains('{speed}'));
  });
}
