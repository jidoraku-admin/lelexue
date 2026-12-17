// C-IN-18 契约测试（S-54-a）：用一份最小的「假版本」数据，不改任何 .dart，
// 只换 ChemistryEdition 上下文与数据目录，即可读出单元清单与题目。
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle, ByteData;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';
import 'package:lelexue_chemistry/content/unit_manifest.dart';

/// 内存资源包：只含测试里构造的最小假数据（契约第 5 节允许的例外）。
class _MemoryBundle extends AssetBundle {
  _MemoryBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw StateError('无此资源：$key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final s = files[key];
    if (s == null) throw StateError('无此资源：$key');
    return s;
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

const _manifest = '''
{"units":[{"unit":1,"title":"假单元","questionSets":[
  {"set":"FA","quizTitle":"假题组","label":"假题组","review":true}]}]}
''';

const _questions = '''
{"safetyTip":"假提示","sets":[{"set":"FA","questions":[
  {"id":"fa-q1","knowledgePointId":"chemistry.fake.v1.u01.k001","level":1,
   "prompt":"假题干","options":["甲","乙"],"answerIndex":0,"explanation":"假解释"}]}]}
''';

void main() {
  tearDown(ChemistryEdition.reset);

  test('默认册路径带版本与册', () {
    expect(
      chemistryAssetPath('data/chemistry_units.json'),
      'assets/rj/g9a/data/chemistry_units.json',
    );
    expect(chemistryShortId('chemistry.g9.v1.u02.k001'), 'u02.k001');
    expect(chemistryFullId('u02.k001'), 'chemistry.g9.v1.u02.k001');
  });

  test('动画资源键带版本与册，换册后键随之变化（H-14）', () {
    expect(
      chemistryAnimationKey('c1.beaker_fix').value,
      'chemistry.rj.g9a.c1.beaker_fix',
    );
    ChemistryEdition.current = const ChemistryEdition(
      edition: 'fk',
      volume: 'g1a',
      idPrefix: 'chemistry.fake.v1.',
    );
    expect(
      chemistryAnimationKey('c1.beaker_fix').value,
      'chemistry.fk.g1a.c1.beaker_fix',
    );
  });

  test('换成假版本、假册：只换上下文与数据即可读出单元与题目', () async {
    ChemistryEdition.current = const ChemistryEdition(
      edition: 'fk',
      volume: 'g1a',
      idPrefix: 'chemistry.fake.v1.',
    );
    final bundle = _MemoryBundle({
      'assets/fk/g1a/data/chemistry_units.json': _manifest,
      'assets/fk/g1a/data/chemistry_unit1_questions.json': _questions,
    });

    final manifest = await loadUnitManifest(bundle);
    expect(manifest.single.title, '假单元');
    expect(manifest.single.questionSets.single.set, 'FA');

    final set = await loadUnitQuestions(bundle, 1);
    final q = set.of('FA').single;
    expect(q.prompt, '假题干');
    expect(chemistryShortId(q.knowledgePointId), 'u01.k001');
  });

  test('假版本下读不到现册数据（路径互相隔离）', () async {
    ChemistryEdition.current = const ChemistryEdition(
      edition: 'fk',
      volume: 'g1a',
      idPrefix: 'chemistry.fake.v1.',
    );
    final bundle = _MemoryBundle({
      'assets/rj/g9a/data/chemistry_units.json': _manifest,
    });
    expect(loadUnitManifest(bundle), throwsStateError);
  });
}
