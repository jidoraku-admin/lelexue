// 英语考试听音题：每道题都必须有能播的录音——没有录音就不能通过。
// 检查的是 App 真正播放走的路径：语音索引 audio_index.json（正常速和 slow|慢速）→ 包内 wav 文件，
// 而不只是题上写的 params.audio。另核对：文件是合法 wav、时长 > 0.3 秒、答案就是录音读的词。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 读 wav 头，返回时长（秒）；不是合法 PCM wav 返回 -1。
double _wavSeconds(List<int> b) {
  if (b.length < 44 || String.fromCharCodes(b.sublist(0, 4)) != 'RIFF' || String.fromCharCodes(b.sublist(8, 12)) != 'WAVE') {
    return -1;
  }
  final bd = ByteData.sublistView(Uint8List.fromList(b));
  int? byteRate;
  int? dataLen;
  var p = 12;
  while (p + 8 <= b.length) {
    final id = String.fromCharCodes(b.sublist(p, p + 4));
    final len = bd.getUint32(p + 4, Endian.little);
    if (id == 'fmt ') byteRate = bd.getUint32(p + 16, Endian.little);
    if (id == 'data') {
      dataLen = len > b.length - p - 8 ? b.length - p - 8 : len;
      break;
    }
    p += 8 + len + (len & 1);
  }
  if (byteRate == null || byteRate == 0 || dataLen == null) return -1;
  return dataLen / byteRate;
}

void main() {
  const root = 'assets';
  final index = (jsonDecode(File('$root/audio/audio_index.json').readAsStringSync()) as Map<String, dynamic>).cast<String, String>();
  final lower = {for (final e in index.entries) e.key.toLowerCase(): e.value};
  String? lookup(String k) => index[k] ?? lower[k.toLowerCase()];

  final items = <Map<String, dynamic>>[];
  for (final f in Directory('$root/data/exam').listSync().whereType<File>().where((f) => f.path.endsWith('items.json'))) {
    final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final it in (j['items'] as List).cast<Map<String, dynamic>>()) {
      items.add({...it, '_file': f.uri.pathSegments.last});
    }
  }
  final listening = items.where((it) => (it['itemType'] as String? ?? '').contains('listen') || (it['params'] as Map?)?['audio'] != null).toList();

  test('有听音题（不能因为解析丢题而悄悄变成 0 道）', () {
    expect(listening.length, greaterThanOrEqualTo(30));
  });

  test('每道听音题都有录音标签，正常速和慢速录音都在索引里、文件存在、合法 wav、时长 > 0.3 秒', () {
    final problems = <String>[];
    for (final it in listening) {
      final id = it['id'];
      final params = (it['params'] as Map?) ?? const {};
      final label = params['audioLabel'];
      if (label is! String || label.isEmpty) {
        problems.add('$id：没有 params.audioLabel（App 不画播放键，学生听不到）');
        continue;
      }
      for (final slow in [false, true]) {
        final key = slow ? 'slow|$label' : label;
        final file = lookup(key);
        if (file == null) {
          problems.add('$id：语音索引里没有「$key」');
          continue;
        }
        final f = File('$root/audio/$file');
        if (!f.existsSync()) {
          problems.add('$id：索引指向的文件不存在 audio/$file');
          continue;
        }
        final sec = _wavSeconds(f.readAsBytesSync());
        if (sec <= 0.3) problems.add('$id：audio/$file 不是合法 wav 或太短（$sec 秒）');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('听音题的答案就是录音读的词；题上写的录音文件与索引里正常速文件一致', () {
    final problems = <String>[];
    for (final it in listening) {
      final params = (it['params'] as Map?) ?? const {};
      final label = params['audioLabel'];
      if (label is! String) continue;
      final opts = (it['options'] as List).map((o) => (o as Map)['text'] as String).toList();
      final ans = opts[(it['answer'] as Map)['index'] as int];
      if (ans.trim().toLowerCase() != label.trim().toLowerCase()) problems.add('${it['id']}：答案「$ans」和录音词「$label」不一致');
      final claimed = params['audio'];
      final actual = lookup(label);
      if (claimed is String && actual != null && claimed.split('/').last != actual.split('/').last) {
        problems.add('${it['id']}：题上写 $claimed，索引里是 $actual');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
