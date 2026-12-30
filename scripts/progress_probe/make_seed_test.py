#!/usr/bin/env python3
"""把旧版 hub_entry_play_test.dart 改成「跑完五科入口流程后导出进度快照」的种子用例。

用法：make_seed_test.py <旧版 hub_entry_play_test.dart> <输出 dart 文件>
快照由环境变量 PROBE_FIXTURE 指定路径，内容：
  progress：学科进度存储里所有键值（ProgressKey.value → JSON）
  prefs：SharedPreferences 里所有键值（英语旧键等）
只用自造数据（用户 s-hub-play），不碰真实账号。
"""
import sys, re

src = open(sys.argv[1], encoding='utf-8').read()

# 1. 记录存储同时保存全部键值。
src = src.replace(
    "class _RecordingStorage extends InMemoryProgressStorage {\n  final List<String> writes = [];\n",
    "final Map<String, String> _allProgress = {};\n"
    "class _RecordingStorage extends InMemoryProgressStorage {\n  final List<String> writes = [];\n"
    "  @override\n  Future<void> remove(ProgressKey key) { _allProgress.remove(key.value); return super.remove(key); }\n",
    1)
src = src.replace(
    "    writes.add(key.value);\n",
    "    writes.add(key.value);\n    _allProgress[key.value] = value;\n", 1)
# 2. 各用例共用一份 SharedPreferences（不再每个用例清空），最后导出。
src = src.replace("    SharedPreferences.setMockInitialValues({});\n", "", 1)
src = src.replace(
    "  setUp(() {",
    "  setUpAll(() => SharedPreferences.setMockInitialValues({}));\n"
    "  tearDownAll(() async {\n"
    "    final prefs = await SharedPreferences.getInstance();\n"
    "    final p = <String, Object>{for (final k in prefs.getKeys()) k: prefs.get(k)!};\n"
    "    File(Platform.environment['PROBE_FIXTURE']!).writeAsStringSync(\n"
    "        jsonEncode({'progress': _allProgress, 'prefs': p}));\n"
    "  });\n  setUp(() {", 1)
open(sys.argv[2], 'w', encoding='utf-8').write(src)
