import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_pitch_observation.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  group('观测关纯逻辑', () {
    test('正确预测为变高，其余为错', () {
      expect(kCorrectPitchPrediction, PitchPrediction.higher);
      expect(isPredictionCorrect(PitchPrediction.higher), isTrue);
      expect(isPredictionCorrect(PitchPrediction.lower), isFalse);
      expect(isPredictionCorrect(PitchPrediction.same), isFalse);
    });

    test('档位与振动次数一一对应，越界报错', () {
      expect(cyclesForLevel(kPitchLevelMin), 1);
      expect(cyclesForLevel(kPitchLevelMax), 5);
      expect(() => cyclesForLevel(0), throwsRangeError);
      expect(() => cyclesForLevel(6), throwsRangeError);
    });

    test('波形采样点数量正确，取值在 [-1, 1]', () {
      final pts = wavePoints(cycles: 3, samples: 60);
      expect(pts.length, 60);
      expect(pts.every((v) => v >= -1.0000001 && v <= 1.0000001), isTrue);
      expect(pts.first.abs() < 1e-9, isTrue);
    });

    test('档位越高，波形过零点越多（振动更密）', () {
      int zeroCrossings(List<double> ys) {
        var n = 0;
        for (var i = 1; i < ys.length; i++) {
          if ((ys[i - 1] < 0) != (ys[i] < 0)) n++;
        }
        return n;
      }

      final low = zeroCrossings(wavePoints(cycles: 1));
      final high = zeroCrossings(wavePoints(cycles: 5));
      expect(high, greaterThan(low));
    });

    test('对照结论区分预测正确与错误', () {
      expect(observationConclusion(PitchPrediction.higher), contains('预测正确'));
      expect(observationConclusion(PitchPrediction.lower), contains('不一致'));
    });
  });

  group('观测关页面', () {
    testWidgets('入口可进入观测关', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('test-student'),
            subject: SubjectCode.physics,
            onExit: () {},
          ),
        ),
      );
      await tester.tap(find.textContaining('第二章 观测'));
      await tester.pumpAndSettle();
      expect(find.byType(Ch02PitchObservationPage), findsOneWidget);
    });

    testWidgets('未预测前不能调节，预测后才出现滑块', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Ch02PitchObservationPage()),
      );
      expect(find.byKey(const Key('pitch-slider')), findsNothing);
    });

    testWidgets('预测错误给出追问，只能预测一次', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Ch02PitchObservationPage()),
      );
      await tester.tap(find.byKey(const Key('pitch-predict-lower')));
      await tester.pump();
      expect(find.textContaining('别急'), findsOneWidget);
      expect(find.byKey(const Key('pitch-slider')), findsOneWidget);

      await tester.tap(find.byKey(const Key('pitch-predict-higher')));
      await tester.pump();
      expect(find.text('你的预测：变低。'), findsOneWidget);
    });

    testWidgets('调节后才能对照，对照给出结论', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Ch02PitchObservationPage()),
      );
      await tester.tap(find.byKey(const Key('pitch-predict-higher')));
      await tester.pump();

      final compare = find.byKey(const Key('pitch-compare'));
      expect(tester.widget<ElevatedButton>(compare).onPressed, isNull);

      tester.widget<Slider>(find.byKey(const Key('pitch-slider'))).onChanged!(
        4,
      );
      await tester.pump();
      expect(find.textContaining('第 4 档'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(compare).onPressed, isNotNull);

      await tester.tap(compare);
      await tester.pump();
      expect(find.textContaining('预测正确'), findsOneWidget);
    });
  });
}
