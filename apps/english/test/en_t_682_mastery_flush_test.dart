import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/mastery_publisher.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/unit_index.dart';
import 'package:lelexue_english/domain/mastery.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-682：结算出现即补发排队中的掌握事件（mastery/events）。
class _Id implements StudentIdentity {
  @override
  String? get userId => 'u1';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('结算补发：排队的掌握事件发出并出队', () async {
    final store = ProgressStore(unitCode: 'Unit 1');
    final p = Progress();
    p.pendingAchievements.add(
      MasteryAchievement(
        knowledgePointId: 'english.g3.v1.u01.k001',
        level: 1,
        achievedAt: DateTime.utc(2026, 12, 27),
      ),
    );
    await store.save(p);
    final sent = <Map<String, Object?>>[];
    final n = await flushPendingMastery(
      publisher: MasteryPublisher(
        identity: _Id(),
        sender: (m) async => sent.add(m),
      ),
      loadUnits: () async => const [
        UnitIndexEntry(
          assetPath: '',
          code: 'Unit 1',
          title: 't',
          validation: 'passed',
        ),
      ],
    );
    expect(n, 1);
    expect(sent.single['knowledgePointId'], 'english.g3.v1.u01.k001');
    expect((await store.load()).pendingAchievements, isEmpty);
  });
}
