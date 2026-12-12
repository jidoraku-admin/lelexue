import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/guardian_consent.dart';
import 'package:lelexue_english/domain/identity_service_config.dart';
import 'package:lelexue_english/domain/legal_document.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/english_session.dart';
import 'package:lelexue_english/ui/guardian_consent_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';

const _reviewed = LegalDocument(
  title: '隐私政策',
  version: 'v1',
  reviewed: true,
  body: '正文',
);
const _unreviewed = LegalDocument(
  title: '隐私政策',
  version: '',
  reviewed: false,
  body: '',
);

Future<ConsentOutcome> _noop(String p, bool c) async =>
    const ConsentOutcome.failure(ConsentError.rejected);

Widget _host(
  StudentIdentity id,
  Future<LegalDocument> Function() policy, {
  bool configured = true,
  List<String>? seen,
}) {
  return MaterialApp(
    home: EnglishSession(
      identity: id,
      child: Builder(
        builder: (c) => TextButton(
          key: const Key('go'),
          onPressed: () => openGuardianConsent(
            c,
            parentId: 'p1',
            loadPolicy: policy,
            submitFactory: (p, s, v) {
              seen?.addAll([p, s, v]);
              return configured ? _noop : null;
            },
          ),
          child: const Text('go'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('政策为法务已审版本且学生已知时打开同意页', (t) async {
    final seen = <String>[];
    await t.pumpWidget(
      _host(HubStudentIdentity('s1'), () async => _reviewed, seen: seen),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.byType(GuardianConsentPage), findsOneWidget);
    expect(seen, ['p1', 's1', 'v1']);
  });

  testWidgets('政策未审不打开', (t) async {
    await t.pumpWidget(
      _host(HubStudentIdentity('s1'), () async => _unreviewed),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.byType(GuardianConsentPage), findsNothing);
  });

  testWidgets('学生未知不打开', (t) async {
    await t.pumpWidget(
      _host(const NoStudentIdentity(), () async => _reviewed),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.byType(GuardianConsentPage), findsNothing);
  });

  testWidgets('服务未配置不打开', (t) async {
    await t.pumpWidget(
      _host(
        HubStudentIdentity('s1'),
        () async => _reviewed,
        configured: false,
      ),
    );
    await t.tap(find.byKey(const Key('go')));
    await t.pumpAndSettle();
    expect(find.byType(GuardianConsentPage), findsNothing);
  });

  test('createConsentSubmit：未配置为 null；提交带口令', () async {
    expect(
      createConsentSubmit(
        parentId: 'p1',
        studentId: 's1',
        version: 'v1',
        baseUrl: '',
      ),
      isNull,
    );
    final bodies = <Map<String, dynamic>>[];
    Uri? url;
    final client = MockClient((req) async {
      url = req.url;
      bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
      return http.Response('{}', 201);
    });
    final submit = createConsentSubmit(
      parentId: 'p1',
      studentId: 's1',
      version: 'v1',
      baseUrl: 'https://id.example.com',
      client: client,
    )!;
    final o = await submit('secret', true);
    expect(o.ok, isTrue);
    expect(url!.path, '/api/identity/parents/p1/students/s1/consent');
    expect(bodies.single['password'], 'secret');
    expect(bodies.single['purpose'], 'guardian-consent:v1');
    final o2 = await submit('x', false);
    expect(o2.error, ConsentError.badRequest);
    expect(bodies.length, 1);
  });
}
