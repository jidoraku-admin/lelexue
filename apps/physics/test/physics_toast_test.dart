import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/physics_toast.dart';
import 'package:shared/widgets/widgets.dart' show LxColors, LxTheme;

void main() {
  test('physicsToast 用 v2 令牌：文字色底、圆角、字号≥16', () {
    final t = physicsToast('hi', key: const Key('k'));
    expect(t.key, const Key('k'));
    expect(t.backgroundColor, LxColors.text);
    final shape = t.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(LxTheme.cardRadius / 2));
    final text = t.content as Text;
    expect(text.data, 'hi');
    expect(text.style!.fontSize, greaterThanOrEqualTo(16));
  });
}
