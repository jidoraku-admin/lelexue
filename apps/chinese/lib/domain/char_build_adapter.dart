// CH-86 要求页 01：把字卡题转成共通拖拽搭建配置 DragBuildConfig。
// 引擎只负责摆放与锁定；对错与上报由 CharBuildSession 统一做，所以这里 onAnswer 不上报。

import 'package:shared/game_kit/game_kit.dart';

import 'char_build_data.dart';

const charPartKind = 'part';

List<DragSlot> charBuildSlots(String layout) => switch (layout) {
  'left-right' => const [
    DragSlot(id: 'l', acceptsKind: {charPartKind}, row: 0, col: 0),
    DragSlot(id: 'r', acceptsKind: {charPartKind}, row: 0, col: 1),
  ],
  'top-bottom' => const [
    DragSlot(id: 't', acceptsKind: {charPartKind}, row: 0, col: 0),
    DragSlot(id: 'b', acceptsKind: {charPartKind}, row: 1, col: 0),
  ],
  'outside-in' => const [
    DragSlot(id: 'o', acceptsKind: {charPartKind}, row: 0, col: 0),
    DragSlot(id: 'i', acceptsKind: {charPartKind}, row: 1, col: 0),
  ],
  _ => throw ArgumentError('布局不认识：$layout'),
};

/// [candidates]：本题可用部件字（含干扰块）。部件 id 为 `p<序号>`。
DragBuildConfig buildCharBuildConfig(
  CharBuildItem item,
  List<String> candidates, {
  int shuffleSeed = 0,
}) {
  final ids = <String, String>{}; // 部件字 → 部件 id
  for (final c in candidates) {
    ids.putIfAbsent(c, () => 'p${ids.length}');
  }
  return DragBuildConfig(
    onAnswer: (_) {},
    id: item.id,
    slots: charBuildSlots(item.layout),
    parts: [
      for (final e in ids.entries)
        DragPart(
          id: e.value,
          kind: charPartKind,
          label: e.key,
          reusable: item.parts.where((p) => p.text == e.key).length > 1,
        ),
    ],
    layout: BuildLayout.grid,
    solution: {for (final e in item.solution.entries) e.key: ids[e.value]!},
    checkMode: CheckMode.onSubmit,
    lockCorrect: true,
    allowHints: true,
    shuffleSeed: shuffleSeed,
  );
}
