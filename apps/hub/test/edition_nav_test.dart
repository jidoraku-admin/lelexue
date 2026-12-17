import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/edition_nav.dart';

// 测试用最小假数据（契约 1.3 的结构），编码与名称仅用于构造场景。
Map<String, Object?> _vol(
  String code,
  String name, [
  String status = 'published',
]) => {
  'code': code,
  'name': name,
  'catalog': '$code/catalog.json',
  'status': status,
};

Map<String, Object?> _grade(int g, List<Map<String, Object?>> vols) => {
  'grade': g,
  'name': '年级$g',
  'stage': 'primary',
  'volumes': vols,
};

Map<String, Object?> _edition(String code, List<Map<String, Object?>> grades) =>
    {'code': code, 'name': '版本$code', 'grades': grades};

Map<String, Object?> _doc(
  List<Map<String, Object?>> editions, {
  String de = 'aaa',
  String dv = 'g3a',
}) => {
  'schema': 1,
  'defaultEdition': de,
  'defaultVolume': dv,
  'editions': editions,
};

final _single = _doc([
  _edition('aaa', [
    _grade(3, [_vol('g3a', '上册')]),
  ]),
]);

final _multi = _doc([
  _edition('aaa', [
    _grade(3, [_vol('g3a', '上册'), _vol('g3b', '下册')]),
    _grade(4, [_vol('g4a', '上册')]),
  ]),
  _edition('bbb', [
    _grade(3, [_vol('g3a', '上册')]),
  ]),
]);

void main() {
  group('解析', () {
    test('只保留 published 的册，draft 不展示', () {
      final c = EditionCatalog.parse(
        _doc([
          _edition('aaa', [
            _grade(3, [_vol('g3a', '上册'), _vol('g3b', '下册', 'draft')]),
          ]),
        ]),
      );
      expect(c.editions.single.grades.single.volumes.length, 1);
      expect(c.find(edition: 'aaa', volume: 'g3b'), isNull);
    });

    test('格式错误不抛异常，目录为空', () {
      final c = EditionCatalog.parse('坏数据');
      expect(c.editions, isEmpty);
      expect(c.defaultChoice, isNull);
    });

    test('默认指向无效时取第一个已发布册', () {
      final c = EditionCatalog.parse(
        _doc(
          [
            _edition('aaa', [
              _grade(3, [_vol('g3a', '上册')]),
            ]),
          ],
          de: 'zzz',
          dv: 'g9a',
        ),
      );
      expect(
        c.defaultChoice,
        const VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3a'),
      );
    });
  });

  group('单选项自动跳过', () {
    test('每科一册：直接选定，无需任何选择', () {
      final nav = EditionNavigator(EditionCatalog.parse(_single));
      final step = nav.next();
      expect(step.isDone, isTrue);
      expect(
        step.choice,
        const VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3a'),
      );
    });

    test('多选项逐层出现，单选项层级被跳过', () {
      final nav = EditionNavigator(EditionCatalog.parse(_multi));
      var step = nav.next();
      expect(step.level, NavLevel.edition);
      expect(step.options.map((o) => o.key), ['aaa', 'bbb']);

      nav.selectEdition('bbb'); // bbb 只有一个年级一个册：后两层自动跳过
      step = nav.next();
      expect(step.isDone, isTrue);
      expect(step.choice!.edition, 'bbb');

      nav.selectEdition('aaa');
      step = nav.next();
      expect(step.level, NavLevel.grade);
      nav.selectGrade(4); // 4 年级只有一册
      expect(nav.next().choice!.volume, 'g4a');

      nav.selectGrade(3);
      step = nav.next();
      expect(step.level, NavLevel.volume);
      expect(step.options.map((o) => o.name), ['上册', '下册']);
      nav.selectVolume('g3b');
      expect(
        nav.next().choice,
        const VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3b'),
      );
    });
  });

  group('记住选择与改选', () {
    test('无记忆落默认册；记住后再次进入直达该册', () {
      final c = EditionCatalog.parse(_multi);
      final memory = InMemoryEditionMemory();
      expect(
        landingChoice(
          catalog: c,
          memory: memory,
          userId: 'u1',
          subject: 'english',
        ),
        const VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3a'),
      );

      const picked = VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3b');
      rememberChoice(
        memory: memory,
        userId: 'u1',
        subject: 'english',
        choice: picked,
      );
      expect(
        landingChoice(
          catalog: c,
          memory: memory,
          userId: 'u1',
          subject: 'english',
        ),
        picked,
      );
      // 记忆按 (用户, 科目) 隔离
      expect(memory.read('u1', 'math'), isNull);
      expect(memory.read('u2', 'english'), isNull);
    });

    test('改选后进入新册', () {
      final c = EditionCatalog.parse(_multi);
      final memory = InMemoryEditionMemory();
      rememberChoice(
        memory: memory,
        userId: 'u1',
        subject: 'english',
        choice: const VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3a'),
      );
      final nav = EditionNavigator(c)..reset();
      nav.selectEdition('bbb');
      final next = nav.next().choice!;
      rememberChoice(
        memory: memory,
        userId: 'u1',
        subject: 'english',
        choice: next,
      );
      expect(
        landingChoice(
          catalog: c,
          memory: memory,
          userId: 'u1',
          subject: 'english',
        ),
        next,
      );
    });

    test('记忆的册已不再发布时回落默认册', () {
      final c = EditionCatalog.parse(_single);
      final memory = InMemoryEditionMemory()
        ..write(
          'u1',
          'english',
          const VolumeChoice(edition: 'old', grade: 9, volume: 'g9a'),
        );
      expect(
        landingChoice(
          catalog: c,
          memory: memory,
          userId: 'u1',
          subject: 'english',
        ),
        c.defaultChoice,
      );
    });

    test('选择可序列化往返（本地存储与进度同步用）', () {
      const v = VolumeChoice(edition: 'aaa', grade: 3, volume: 'g3a');
      expect(VolumeChoice.fromJson(v.toJson()), v);
      expect(VolumeChoice.fromJson({'edition': 1}), isNull);
    });
  });

  group('今日小任务直达', () {
    test('任务携带的册直接进入，且不改记忆', () {
      final c = EditionCatalog.parse(_multi);
      final memory = InMemoryEditionMemory();
      final t = taskChoice(
        catalog: c,
        memory: memory,
        userId: 'u1',
        subject: 'english',
        taskEdition: 'bbb',
        taskVolume: 'g3a',
      );
      expect(t!.edition, 'bbb');
      expect(memory.read('u1', 'english'), isNull);
    });

    test('任务的册失效时回落到落点', () {
      final c = EditionCatalog.parse(_multi);
      final t = taskChoice(
        catalog: c,
        memory: InMemoryEditionMemory(),
        userId: 'u1',
        subject: 'english',
        taskEdition: 'zzz',
        taskVolume: 'g1a',
      );
      expect(t, c.defaultChoice);
    });
  });
}
