/// 内容录入表单模型与校验（WBS 1.2，英语-02）。
///
/// 覆盖：学段、册、单元、知识点、词汇、句型、例句、题型模板。
/// 只做逐字段校验，返回错误列表；批量导入（1.3）与整体校验（1.4）不在此处。
library;

/// 知识点编码：english.g<年级>.v<册>.u<单元>.k<序号>，例 english.g3.v1.u01.k001。
final RegExp kKnowledgeCodePattern = RegExp(
  r'^english\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$',
);

class EntryError {
  const EntryError(this.field, this.message);
  final String field;
  final String message;
  @override
  String toString() => '$field: $message';
}

/// 录入的内容类型，决定必填字段。
enum EntryKind {
  stage,
  book,
  unit,
  knowledgePoint,
  word,
  sentence,
  example,
  template,
}

class ContentEntry {
  const ContentEntry(this.kind, this.fields);
  final EntryKind kind;
  final Map<String, String> fields;
}

const Map<EntryKind, List<String>> kRequiredFields = {
  EntryKind.stage: ['id', 'name'],
  EntryKind.book: ['id', 'stageId', 'name'],
  EntryKind.unit: ['id', 'bookId', 'title'],
  EntryKind.knowledgePoint: ['id', 'unitId', 'name', 'pattern'],
  EntryKind.word: ['en', 'zh', 'unitId', 'page'],
  EntryKind.sentence: ['pattern', 'zh', 'unitId', 'knowledgePointId'],
  EntryKind.example: ['en', 'zh', 'sentenceId'],
  EntryKind.template: ['id', 'name', 'knowledgePointId'],
};

/// 校验一条录入内容；空列表表示通过。
List<EntryError> validateEntry(ContentEntry e) {
  final errors = <EntryError>[];
  for (final f in kRequiredFields[e.kind]!) {
    if ((e.fields[f] ?? '').trim().isEmpty) {
      errors.add(EntryError(f, '必填'));
    }
  }
  final code = e.fields['id'];
  if (e.kind == EntryKind.knowledgePoint &&
      code != null &&
      code.isNotEmpty &&
      !kKnowledgeCodePattern.hasMatch(code)) {
    errors.add(const EntryError('id', '知识点编码格式应为 english.g3.v1.u01.k001'));
  }
  final kp = e.fields['knowledgePointId'];
  if (kp != null && kp.isNotEmpty && !kKnowledgeCodePattern.hasMatch(kp)) {
    errors.add(const EntryError('knowledgePointId', '知识点编码格式不正确'));
  }
  final page = e.fields['page'];
  if (page != null && page.isNotEmpty) {
    final n = int.tryParse(page);
    if (n == null || n <= 0) errors.add(const EntryError('page', '页码须为正整数'));
  }
  final en = e.fields['en'];
  if (en != null && en.isNotEmpty && !RegExp(r'[A-Za-z]').hasMatch(en)) {
    errors.add(const EntryError('en', '英文内容须含字母'));
  }
  return errors;
}

/// 批次内编号唯一（同类型下 id 不得重复），返回重复的 id。
List<String> duplicateIds(Iterable<ContentEntry> entries) {
  final seen = <String>{};
  final dup = <String>{};
  for (final e in entries) {
    final id = e.fields['id'];
    if (id == null || id.isEmpty) continue;
    if (!seen.add('${e.kind.name}:$id')) dup.add(id);
  }
  return dup.toList()..sort();
}
