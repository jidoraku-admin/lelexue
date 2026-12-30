import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/editions.dart';

void main() {
  final ed = PhysicsEditions.parse(
    File('assets/editions.json').readAsStringSync(),
  );

  test('默认册与缺省参数指向已发布目录，且文件存在', () {
    final path = ed.catalogAsset(null, null);
    expect(File(path).existsSync(), isTrue);
    expect(ed.catalogAsset('pep', 'g8a'), path);
  });

  test('未知版本或册回落默认册', () {
    final path = ed.catalogAsset(null, null);
    expect(ed.catalogAsset('xyz', 'g9z'), path);
    expect(ed.catalogAsset('pep', 'g8b'), path);
  });

  test('未 published 的版本册回落默认册', () {
    final e = PhysicsEditions.parse(
      '{"defaultEdition":"pep","defaultVolume":"g8a","editions":['
      '{"code":"pep","volumes":['
      '{"code":"g8a","catalog":"a.json","status":"published"},'
      '{"code":"g8b","catalog":"b.json","status":"draft"}]}]}',
    );
    expect(e.catalogAsset('pep', 'g8b'), 'assets/a.json');
  });

  test('ensureLoaded 按 editions.json 解析目录并读取', () async {
    final saved = PhysicsCatalog.isLoaded ? PhysicsCatalog.current : null;
    PhysicsCatalog.resetForTest();
    final reads = <String>[];
    final c = await PhysicsCatalog.ensureLoaded(
      edition: 'nope',
      read: (a) async {
        reads.add(a);
        return File(a).readAsStringSync();
      },
    );
    expect(reads, ['assets/editions.json', 'assets/pep/g8a/data/catalog.json']);
    expect(c.unitCount, greaterThan(0));
    if (saved != null) PhysicsCatalog.current = saved;
  });
}
