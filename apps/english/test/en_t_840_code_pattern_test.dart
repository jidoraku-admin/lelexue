import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';

/// EN-T-840：客户端校验与服务端一致（册 v 只许 1 或 2，年级 1～2 位）。
void main() {
  test('知识点编码格式与服务端一致', () {
    expect(kKnowledgeCodePattern.hasMatch('english.g3.v1.u01.k001'), isTrue);
    expect(kKnowledgeCodePattern.hasMatch('english.g12.v2.u06.k120'), isTrue);
    expect(kKnowledgeCodePattern.hasMatch('english.g3.v3.u01.k001'), isFalse);
    expect(kKnowledgeCodePattern.hasMatch('english.g3.v0.u01.k001'), isFalse);
    expect(kKnowledgeCodePattern.hasMatch('english.g123.v1.u01.k001'), isFalse);
  });
}
