import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lelexue_english/domain/legal_document.dart';
import 'package:lelexue_english/ui/legal_page.dart';

void main() {
  Widget host(Future<LegalDocument> Function(String) loader) => MaterialApp(
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () => openLegal(c, legalPrivacyAsset, loader: loader),
        child: const Text('go'),
      ),
    ),
  );

  testWidgets('未审文档只显示待提供', (t) async {
    await t.pumpWidget(
      host(
        (_) async => const LegalDocument(
          title: '隐私政策',
          version: '',
          reviewed: false,
          body: '',
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('该文档的法务已审版本待提供'), findsOneWidget);
  });

  testWidgets('读取失败按未审处理', (t) async {
    await t.pumpWidget(host((_) async => throw Exception('x')));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('该文档的法务已审版本待提供'), findsOneWidget);
  });

  testWidgets('已审文档展示版本与正文', (t) async {
    await t.pumpWidget(
      host(
        (_) async => const LegalDocument(
          title: '隐私政策',
          version: 'v1',
          reviewed: true,
          body: '正文X',
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('版本：v1'), findsOneWidget);
    expect(find.text('正文X'), findsOneWidget);
  });
}
