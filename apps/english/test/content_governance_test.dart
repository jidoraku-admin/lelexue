import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/content_governance.dart';
import 'package:lelexue_english/domain/content_release.dart';

const draft = [
  ContentEntry(EntryKind.stage, {'id': 's3', 'name': '三年级'}),
  ContentEntry(EntryKind.book, {'id': 'b1', 'stageId': 's3', 'name': '上册'}),
];
final t0 = DateTime(2026, 12, 4);

ContentGovernance setup({bool sources = true}) {
  final g = ContentGovernance(ContentReleaseStore());
  g.assignRole('ed', ContentRole.editor);
  g.assignRole('p1', ContentRole.publisher);
  g.assignRole('p2', ContentRole.publisher);
  if (sources) {
    g.recordSource('ed', 's3', 'PDF p.1');
    g.recordSource('ed', 'b1', 'PDF p.2');
  }
  return g;
}

void main() {
  test('来源记录来源与录入人；空来源与非录入员被拒', () {
    final g = setup();
    expect(g.sourceOf('s3')!.editorId, 'ed');
    expect(g.recordSource('ed', 'x', ' '), GovernanceError.missingSource);
    expect(g.recordSource('p1', 'x', 'PDF'), GovernanceError.noPermission);
  });

  test('缺来源不能提交申请', () {
    final g = setup(sources: false);
    expect(g.requestPublish('ed', draft).error, GovernanceError.missingSource);
    expect(g.missingSources(draft), ['s3', 'b1']);
  });

  test('发布员不能提申请，录入员不能确认', () {
    final g = setup();
    expect(g.requestPublish('p1', draft).error, GovernanceError.noPermission);
    final req = g.requestPublish('ed', draft).value!;
    expect(g.approve('ed', req.id, t0).error, GovernanceError.noPermission);
  });

  test('二人确认：确认前不发布，确认后发布且只能确认一次', () {
    final g = setup();
    final req = g.requestPublish('ed', draft, note: 'u1').value!;
    expect(g.store.history, isEmpty);
    expect(g.approve('p1', req.id, t0).value!.version, 1);
    expect(req.approverId, 'p1');
    expect(g.approve('p2', req.id, t0).error, GovernanceError.alreadyApproved);
    expect(g.approve('p1', 9, t0).error, GovernanceError.unknownRequest);
  });

  test('申请人与确认人不得同一人', () {
    final g = setup();
    final req = g.requestPublish('ed', draft).value!;
    g.assignRole('ed', ContentRole.publisher);
    expect(g.approve('ed', req.id, t0).error, GovernanceError.sameApprover);
    expect(g.store.history, isEmpty);
  });

  test('校验不通过不能提交申请', () {
    final g = setup();
    final r = g.requestPublish('ed', [
      const ContentEntry(EntryKind.unit, {'id': 'u01'}),
    ]);
    expect(r.error, GovernanceError.rejectedByValidation);
  });
}
