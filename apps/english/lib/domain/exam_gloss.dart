/// 考场结算「这一局学到了什么」的释义（EN-T-600）：词给中文意思和页码，
/// 摆放里的物品给中文，句子给本单元知识点里的中文说明。数据全部来自单元数据，不在代码里写死课文。
String examLearnedExplanation(
  String name, {
  required Map<String, dynamic> unitJson,
  required Map<String, dynamic> listenPlaceJson,
  required String unitKey,
}) {
  final key = name.trim();
  final lower = key.toLowerCase();
  for (final w in (unitJson['words'] as List? ?? const [])) {
    if (w is Map && '${w['en']}'.toLowerCase() == lower && w['zh'] != null) {
      final page = w['page'];
      return page == null
          ? '$key 的意思是「${w['zh']}」。'
          : '$key 的意思是「${w['zh']}」（课本第 $page 页）。';
    }
  }
  final sentenceZh = (unitJson['sentenceZh'] as Map?)?[key];
  if (sentenceZh != null) return '「$key」的意思是「$sentenceZh」。';
  final unit = (listenPlaceJson['units'] as Map?)?[unitKey] as Map?;
  for (final s in (unit?['slots'] as List? ?? const [])) {
    if (s is Map && '${s['label']}'.toLowerCase() == lower && s['zh'] != null) {
      return '$key 是「${s['zh']}」。';
    }
  }
  for (final k in (unitJson['knowledgePoints'] as List? ?? const [])) {
    if (k is! Map) continue;
    final parts = '${k['pattern']}'.split('/').map((e) => e.trim());
    // 模板句（如 I like ___.）按空格位匹配具体句子。
    final hit = parts.any(
      (t) =>
          t == key ||
          (t.contains('___') &&
              RegExp('^${RegExp.escape(t).replaceAll('___', '.+')}\$')
                  .hasMatch(key)),
    );
    if (!hit) continue;
    final n = '${k['name']}';
    return n.startsWith('整句') ? '「$key」是本单元要会说的整句。' : '「$key」：$n。';
  }
  // 句子没有对应的知识点说明时，至少不再只重复一遍名字。
  if (key.contains(' ')) return '「$key」是本单元学过的句子，跟着读一读。';
  return '本场考场里练对的内容：$key';
}
