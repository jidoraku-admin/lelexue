import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/legal_document.dart';
import 'package:lelexue_english/ui/legal_page.dart';

void main() {
  test('未审、无版本或无正文均不可展示', () {
    expect(LegalDocument.parse('{"title":"a"}').publishable, isFalse);
    expect(
      LegalDocument.parse('{"reviewed":true,"version":"v1","body":""}')
          .publishable,
      isFalse,
    );
    expect(
      LegalDocument.parse('{"reviewed":false,"version":"v1","body":"x"}')
          .publishable,
      isFalse,
    );
    expect(
      LegalDocument.parse('{"reviewed":true,"version":"v1","body":"x"}')
          .publishable,
      isTrue,
    );
  });

  testWidgets('已审文档显示版本与正文', (t) async {
    const d = LegalDocument(
      title: '隐私政策',
      version: 'v1',
      reviewed: true,
      body: '正文内容',
    );
    await t.pumpWidget(const MaterialApp(home: LegalPage(document: d)));
    expect(find.text('版本：v1'), findsOneWidget);
    expect(find.text('正文内容'), findsOneWidget);
  });

  testWidgets('未审文档只显示待提供', (t) async {
    const d = LegalDocument(
      title: '用户协议',
      version: '',
      reviewed: false,
      body: '',
    );
    await t.pumpWidget(const MaterialApp(home: LegalPage(document: d)));
    expect(find.text('该文档的法务已审版本待提供'), findsOneWidget);
  });

  testWidgets('草稿显示标注、版本与正文', (t) async {
    const d = LegalDocument(
      title: '隐私政策',
      version: 'draft-0.1',
      reviewed: false,
      draft: true,
      body: '草稿正文',
    );
    await t.pumpWidget(const MaterialApp(home: LegalPage(document: d)));
    expect(find.text('草稿，待法务复核'), findsOneWidget);
    expect(find.text('草稿正文'), findsOneWidget);
  });
}
