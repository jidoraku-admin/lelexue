import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/minor_mode.dart';
import 'package:lelexue_english/ui/minor_mode_scope.dart';

void main() {
  testWidgets('读取前按未成年人：playtimeLimitEnforced 为真', (t) async {
    late MinorModePolicy p;
    await t.pumpWidget(
      MinorModeScope(
        userId: 'u1',
        transport: null,
        child: Builder(
          builder: (c) {
            p = MinorModeScope.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(p.playtimeLimitEnforced, isTrue);
  });

  testWidgets('成年人无 playtime_limit：不启用', (t) async {
    late MinorModePolicy p;
    await t.pumpWidget(
      MinorModeScope(
        userId: 'u2',
        transport: (_) async => {'minor': false},
        child: Builder(
          builder: (c) {
            p = MinorModeScope.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    await t.pump();
    await t.pump();
    expect(p.playtimeLimitEnforced, isFalse);
  });
}
