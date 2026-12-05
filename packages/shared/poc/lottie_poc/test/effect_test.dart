import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:lottie_poc/effect.dart';
import 'package:lottie_poc/main.dart';

void main() {
  testWidgets('Lottie 一次性特效加载并播放完成后回调', (tester) async {
    var done = false;
    await tester.pumpWidget(MaterialApp(
      home: OneShotEffect(
        bytes: utf8.encode(minimalLottie),
        onCompleted: () => done = true,
      ),
    ));
    await tester.pump();
    expect(find.byType(LottieBuilder), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(done, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(done, isTrue);
  });
}
