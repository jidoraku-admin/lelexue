import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/catalog_gate.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-26：不预加载目录直接启动入口，不白屏。
void main() {
  final saved = PhysicsCatalog.current;
  tearDown(() => PhysicsCatalog.current = saved);

  testWidgets('未预加载目录直接启动：先加载目录再显示首关', (t) async {
    PhysicsCatalog.resetForTest();
    await t.runAsync(() async {
      await t.pumpWidget(const PhysicsFirstSliceApp());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      for (var i = 0; i < 100 && !PhysicsCatalog.isLoaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(PhysicsCatalog.isLoaded, isTrue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });

  testWidgets('目录加载失败显示重试，重试后可进入', (t) async {
    var calls = 0;
    PhysicsCatalog.resetForTest();
    await t.pumpWidget(
      MaterialApp(
        home: CatalogGate(
          load: () async {
            if (++calls == 1) throw StateError('网络失败');
          },
          child: const Text('ok'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('catalog-retry')), findsOneWidget);
    await t.tap(find.byKey(const Key('catalog-retry')));
    await t.pumpAndSettle();
    expect(find.text('ok'), findsOneWidget);
    expect(calls, 2);
  });
}
