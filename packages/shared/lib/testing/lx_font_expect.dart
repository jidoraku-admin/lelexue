// 共通（S-81-g）：widget 测试里一行检查所有文字都走打包字体。
// 用法：await tester.pumpWidget(...); expectAllTextUsesLxFont(tester);
import 'package:flutter_test/flutter_test.dart';

import 'lx_font_scan.dart';

export 'lx_font_scan.dart';

void expectAllTextUsesLxFont(
  WidgetTester tester, {
  Set<String> allowed = const <String>{},
}) {
  final bad = collectLxFontViolations(
    tester.binding.renderViews.first,
    allowed: allowed,
  );
  expect(
    bad,
    isEmpty,
    reason: '以下文字没走 LxTheme.fontFamily（会触发系统回退字体/外部字体请求）：\n'
        '${bad.join("\n")}',
  );
}
