import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/lx_ui.dart';

void main() {
  test('共通主题默认使用打包的中文字体（S-56-a）', () {
    final t = LxTheme.theme();
    expect(t.textTheme.bodyMedium?.fontFamily, LxTheme.fontFamily);
    expect(LxTheme.fontFamily, 'packages/shared/NotoSansSC');
  });
}
