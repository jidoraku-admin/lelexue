/// 批量导入（WBS 1.3，英语-03）：把表格文本解析为录入条目。
///
/// 表格第一行为表头（字段名），分隔符为制表符或逗号；支持双引号包裹含分隔符的单元格。
/// 逐行复用 1.2 的 [validateEntry]；跨行整体校验（编号唯一、知识点映射）属 1.4。
library;

import 'content_entry.dart';

class ImportRowError {
  const ImportRowError(this.row, this.error);

  /// 表格中的行号（表头为第 1 行，数据从第 2 行起）。
  final int row;
  final EntryError error;
  @override
  String toString() => '第 $row 行 $error';
}

class ImportResult {
  const ImportResult(this.entries, this.errors);

  /// 通过逐字段校验的条目。
  final List<ContentEntry> entries;
  final List<ImportRowError> errors;
  bool get ok => errors.isEmpty;
}

/// 解析一行，支持引号与 "" 转义。
List<String> splitRow(String line, String sep) {
  final cells = <String>[];
  final buf = StringBuffer();
  var inQuote = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (inQuote) {
      if (c == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuote = false;
        }
      } else {
        buf.write(c);
      }
    } else if (c == '"') {
      inQuote = true;
    } else if (c == sep) {
      cells.add(buf.toString());
      buf.clear();
    } else {
      buf.write(c);
    }
  }
  cells.add(buf.toString());
  return cells.map((s) => s.trim()).toList();
}

/// 导入一种类型的表格。空行跳过；含逐字段错误的行不进入 entries。
ImportResult importTable(EntryKind kind, String text) {
  final lines = text
      .replaceAll('\r\n', '\n')
      .split('\n')
      .asMap()
      .entries
      .where((e) => e.value.trim().isNotEmpty)
      .toList();
  if (lines.isEmpty) {
    return const ImportResult([], [
      ImportRowError(1, EntryError('表头', '表格为空')),
    ]);
  }
  final head = lines.first.value;
  final sep = head.contains('\t') ? '\t' : ',';
  final header = splitRow(head, sep);
  final errors = <ImportRowError>[];
  for (final f in kRequiredFields[kind]!) {
    if (!header.contains(f)) {
      errors.add(ImportRowError(1, EntryError(f, '表头缺少该列')));
    }
  }
  if (errors.isNotEmpty) return ImportResult(const [], errors);

  final entries = <ContentEntry>[];
  for (final l in lines.skip(1)) {
    final row = l.key + 1;
    final cells = splitRow(l.value, sep);
    if (cells.length > header.length) {
      errors.add(ImportRowError(row, const EntryError('列数', '列数多于表头')));
      continue;
    }
    final fields = <String, String>{};
    for (var i = 0; i < header.length; i++) {
      fields[header[i]] = i < cells.length ? cells[i] : '';
    }
    final entry = ContentEntry(kind, fields);
    final errs = validateEntry(entry);
    if (errs.isEmpty) {
      entries.add(entry);
    } else {
      errors.addAll(errs.map((e) => ImportRowError(row, e)));
    }
  }
  return ImportResult(entries, errors);
}
