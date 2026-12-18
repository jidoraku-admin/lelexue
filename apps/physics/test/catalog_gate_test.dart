import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/core/catalog_gate.dart';
import 'package:lelexue_physics/core/common_texts.dart';

void main() {
  setUp(() {
    PhysicsCatalog.resetForTest();
    CommonText.cached = {'catalogLoadFailed': '失败', 'retry': '重试'};
  });

  testWidgets('不预加载目录：先显示进度，加载后才构建页面', (t) async {
    var built = 0;
    await t.pumpWidget(
      MaterialApp(
        home: CatalogGate(
          builder: (_) {
            built++;
            expect(PhysicsCatalog.isLoaded, isTrue);
            return const Text('ok');
          },
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(built, 0);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
    expect(find.text('ok'), findsOneWidget);
  });

  testWidgets('加载失败显示可重试提示，重试成功后进入页面', (t) async {
    var n = 0;
    await t.pumpWidget(
      MaterialApp(
        home: CatalogGate(
          load: () async {
            if (n++ == 0) throw StateError('x');
          },
          builder: (_) => const Text('ok'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('失败'), findsOneWidget);
    await t.tap(find.byKey(const Key('catalog-retry')));
    await t.pumpAndSettle();
    expect(find.text('ok'), findsOneWidget);
  });
}
