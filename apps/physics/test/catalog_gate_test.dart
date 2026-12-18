import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/catalog_gate.dart';

// PH-IN-26：不预加载目录直接启动，不白屏、不抛错；失败可重试。
void main() {
  late PhysicsCatalog loaded;
  setUp(() {
    loaded = PhysicsCatalog.current;
    PhysicsCatalog.resetForTest();
  });
  tearDown(() => PhysicsCatalog.current = loaded);

  testWidgets('目录未加载：先显示进度，加载后显示内容', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PhysicsCatalogGate(
          load: () async => PhysicsCatalog.current = loaded,
          child: Builder(
            builder: (_) => Text('units-${PhysicsCatalog.current.unitCount}'),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('catalog-loading')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('units-${loaded.unitCount}'), findsOneWidget);
  });

  testWidgets('加载失败：显示重试，点后再次加载成功', (tester) async {
    var n = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PhysicsCatalogGate(
          load: () async {
            if (n++ == 0) throw StateError('x');
            return PhysicsCatalog.current = loaded;
          },
          child: const Text('content'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog-retry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog-retry')));
    await tester.pumpAndSettle();
    expect(find.text('content'), findsOneWidget);
  });
}
