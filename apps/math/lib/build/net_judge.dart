// 第 1 单元 R6「展开图折叠」判定与题目模型（MA-61；要求页 r06-net-folding.md）。
// 学生把展开图的面片放到盒子的面上；底面片已固定，其余 5 片放对才算折成盒。
// 数据里的 layout 由 [foldLayout] 模拟折叠校验：数据与折叠结果不一致、或标为不能折却能折，解析即抛错。
import 'dart:convert';

import '../catalog/kp_id.dart';

const int netDefaultGroupSize = 5;

/// 盒子的六个面（英文键，页面再映射中文）。
const List<String> netFaceNames = [
  'top',
  'bottom',
  'front',
  'back',
  'left',
  'right',
];

const Map<String, String> netOpposite = {
  'top': 'bottom',
  'bottom': 'top',
  'front': 'back',
  'back': 'front',
  'left': 'right',
  'right': 'left',
};

const Map<String, String> netFaceLabel = {
  'top': '上面',
  'bottom': '下面',
  'front': '前面',
  'back': '后面',
  'left': '左面',
  'right': '右面',
};

class NetCell {
  const NetCell(this.row, this.col);
  final int row;
  final int col;
}

class NetPiece {
  const NetPiece({required this.id, required this.shape});
  final String id;
  final String shape;
}

class NetItem {
  const NetItem({
    required this.id,
    required this.knowledgePointId,
    required this.prompt,
    required this.solid,
    required this.pieces,
    required this.layout,
    required this.foldable,
    required this.fixedPiece,
    required this.faces,
    required this.adjacency,
    required this.equivalentPlacements,
    this.hint,
  });
  final String id;
  final String knowledgePointId;
  final String prompt;

  /// 目标几何体：cube / cuboid。
  final String solid;
  final List<NetPiece> pieces;

  /// 面片在展开图网格中的位置，键为面片 id。
  final Map<String, NetCell> layout;
  final bool foldable;

  /// 已固定在底面的面片（折叠的起点）；不能折的题为 null。
  final String? fixedPiece;

  /// 面片 id → 目标面；不能折的题为空。
  final Map<String, String> faces;

  /// 面 → 相邻的四个面；不能折的题为空。
  final Map<String, List<String>> adjacency;

  /// 数据列出的对称等价放法（与 [faces] 同形）。
  final List<Map<String, String>> equivalentPlacements;
  final String? hint;

  int get faceCount => pieces.length;
}

class NetResult {
  const NetResult({
    required this.correct,
    required this.uncoveredFaces,
    this.wrongPieces = const [],
    this.missingFaces = const [],
    this.overlapPairs = const [],
  });
  final bool correct;

  /// 放在了错误盒面上的面片 id（在展开图上标红）。
  final List<String> wrongPieces;

  /// 一片都没放的盒面（缺面，不含已固定的下面）。
  final List<String> missingFaces;

  /// 重叠的两个面：放错的面片所在面，与它实际会折到的面（两面叠在一起）。
  final List<(String, String)> overlapPairs;

  /// 没有被正确面片盖住的面（只告诉哪一面落空，不告诉该放哪片）。
  final List<String> uncoveredFaces;
}

typedef _Orient = Map<String, String>;

_Orient _roll(_Orient s, String toward, String away) => {
  ...s,
  'down': s[toward]!,
  toward: s['up']!,
  'up': s[away]!,
  away: s['down']!,
};

/// 折叠模拟：[cells] 为 6 个格子，[root] 为放在底面的格子下标。
/// 返回每个格子最终折到的盒面；有叠面、断开或格子重复时返回 null。
Map<int, String>? foldLayout(List<NetCell> cells, int root) {
  if (cells.length != 6 || root < 0 || root >= 6) return null;
  final index = <int, int>{};
  for (var i = 0; i < cells.length; i++) {
    final k = cells[i].row * 1000 + cells[i].col;
    if (index.containsKey(k)) return null;
    index[k] = i;
  }
  final result = <int, String>{};
  final used = <String>{};
  final seen = <int>{};
  bool visit(int i, _Orient s) {
    if (!used.add(s['down']!)) return false;
    result[i] = s['down']!;
    seen.add(i);
    final c = cells[i];
    final moves = <(int, int, String, String)>[
      (0, 1, 'east', 'west'),
      (0, -1, 'west', 'east'),
      (1, 0, 'south', 'north'),
      (-1, 0, 'north', 'south'),
    ];
    for (final m in moves) {
      final j = index[(c.row + m.$1) * 1000 + c.col + m.$2];
      if (j == null || seen.contains(j)) continue;
      if (!visit(j, _roll(s, m.$3, m.$4))) return false;
    }
    return true;
  }

  final ok = visit(root, {
    'down': 'bottom',
    'up': 'top',
    'north': 'back',
    'south': 'front',
    'west': 'left',
    'east': 'right',
  });
  if (!ok || result.length != 6) return null;
  return result;
}

/// 左右互换、前后互换（含两者同时互换）的放法：学生从盒子另一侧看，朝向不同，
/// 只要被互换的两个面片形状相同（正方体恒成立）就都算对（MA-102 重玩记录）。
List<Map<String, String>> _mirrorPlacements(NetItem item) {
  if (!item.foldable) return const [];
  String? pieceAt(String face) {
    for (final e in item.faces.entries) {
      if (e.value == face) return e.key;
    }
    return null;
  }

  String? shapeAt(String face) {
    final pid = pieceAt(face);
    if (pid == null) return null;
    for (final p in item.pieces) {
      if (p.id == pid) return p.shape;
    }
    return null;
  }

  final swaps = <Map<String, String>>[];
  final lr = shapeAt('left') == shapeAt('right');
  final fb = shapeAt('front') == shapeAt('back');
  Map<String, String> swap(bool a, bool b) => {
    if (a) ...{'left': 'right', 'right': 'left'},
    if (b) ...{'front': 'back', 'back': 'front'},
  };
  if (lr) swaps.add(swap(true, false));
  if (fb) swaps.add(swap(false, true));
  if (lr && fb) swaps.add(swap(true, true));
  return [
    for (final m in swaps)
      {for (final e in item.faces.entries) e.key: m[e.value] ?? e.value},
  ];
}

/// 判定：[placement] 为面片 id → 放到的面（未放的面片不出现）。
/// 可接受 [NetItem.faces] 或任一等价放法；落空的面取最接近的那种放法来报。
NetResult judgeNet(NetItem item, Map<String, String> placement) {
  final full = <String, String>{
    if (item.fixedPiece != null) item.fixedPiece!: 'bottom',
    ...placement,
  };
  List<String> uncovered(Map<String, String> target) {
    final out = <String>[];
    for (final face in netFaceNames) {
      final ok = target.entries.any(
        (e) => e.value == face && full[e.key] == face,
      );
      if (!ok) out.add(face);
    }
    return out;
  }

  var best = uncovered(item.faces);
  var bestTarget = item.faces;
  for (final eq in [...item.equivalentPlacements, ..._mirrorPlacements(item)]) {
    final u = uncovered(eq);
    if (u.length < best.length) {
      best = u;
      bestTarget = eq;
    }
  }
  final wrong = <String>[];
  final pairs = <(String, String)>[];
  final seenPairs = <String>{};
  placement.forEach((pid, face) {
    final truth = bestTarget[pid];
    if (truth == null || truth == face) return;
    wrong.add(pid);
    // 这片实际折到 truth 面，却被放在 face 面：face 与 truth 两面叠在一起。
    final key = ([face, truth]..sort()).join('|');
    if (seenPairs.add(key)) pairs.add((face, truth));
  });
  final missing = [
    for (final f in netFaceNames)
      if (f != 'bottom' && !placement.values.contains(f)) f,
  ];
  return NetResult(
    correct: best.isEmpty,
    uncoveredFaces: best,
    wrongPieces: wrong,
    missingFaces: missing,
    overlapPairs: pairs,
  );
}

/// 「折不成盒」按钮的判定：只有数据标为不能折的图才判对。
bool judgeCannotFold(NetItem item) => !item.foldable;

FormatException _bad(String id, String msg) => FormatException('$id：$msg');

List<NetItem> parseNetItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final items = <NetItem>[];
  final seen = <String>{};
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    if (id is! String || kp is! String || prompt is! String) {
      throw const FormatException('id、knowledgePoint、prompt 必须是字符串');
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'net') {
      throw _bad(id, 'itemType 须为 math.build，variant 须为 net');
    }
    if (!seen.add(id)) throw _bad(id, 'id 重复');
    if (!isValidKnowledgePointId(kp)) throw _bad(id, 'knowledgePoint 格式不合法');
    final solid = e['solid'];
    if (solid is! String || (solid != 'cube' && solid != 'cuboid')) {
      throw _bad(id, 'solid 须为 cube 或 cuboid');
    }
    final rawPieces = e['pieces'];
    if (rawPieces is! List || rawPieces.length != 6) {
      throw _bad(id, '面数与 $solid 不符，须恰好 6 个面片');
    }
    final pieces = <NetPiece>[];
    for (final p in rawPieces) {
      if (p is! Map<String, dynamic> ||
          p['id'] is! String ||
          p['shape'] is! String) {
        throw _bad(id, 'pieces 每项须含字符串 id、shape');
      }
      pieces.add(NetPiece(id: p['id'] as String, shape: p['shape'] as String));
    }
    final ids = pieces.map((p) => p.id).toSet();
    if (ids.length != 6) throw _bad(id, '面片 id 重复');
    final shapeOf = {for (final p in pieces) p.id: p.shape};
    if (solid == 'cube' && shapeOf.values.toSet().length != 1) {
      throw _bad(id, '正方体的 6 个面形状须相同');
    }
    final rawLayout = e['layout'];
    if (rawLayout is! List || rawLayout.length != 6) {
      throw _bad(id, 'layout 须给出 6 个格子');
    }
    final layout = <String, NetCell>{};
    for (final c in rawLayout) {
      if (c is! Map<String, dynamic> ||
          !ids.contains(c['piece']) ||
          c['row'] is! int ||
          c['col'] is! int) {
        throw _bad(id, 'layout 每项须含已有面片 id 与整数 row、col');
      }
      layout[c['piece'] as String] = NetCell(c['row'] as int, c['col'] as int);
    }
    if (layout.length != 6) throw _bad(id, 'layout 面片重复');
    final foldable = e['foldable'];
    if (foldable is! bool) throw _bad(id, 'foldable 须为布尔值');

    final order = pieces.map((p) => p.id).toList();
    final cells = [for (final pid in order) layout[pid]!];
    String? fixed;
    final faces = <String, String>{};
    final adjacency = <String, List<String>>{};
    final equivalents = <Map<String, String>>[];
    if (foldable) {
      final fp = e['fixedPiece'];
      if (fp is! String || !ids.contains(fp)) {
        throw _bad(id, 'fixedPiece 须是已有面片');
      }
      fixed = fp;
      final rawFaces = e['faces'];
      if (rawFaces is! Map<String, dynamic> || rawFaces.length != 6) {
        throw _bad(id, 'faces 须给出 6 个面片的目标面');
      }
      for (final k in rawFaces.keys) {
        faces[k] = rawFaces[k] as String;
      }
      if (!faces.keys.toSet().containsAll(ids) ||
          faces.values.toSet().length != 6 ||
          !faces.values.every(netFaceNames.contains)) {
        throw _bad(id, 'faces 须把 6 个面片映射到 6 个不同的盒面');
      }
      if (faces[fp] != 'bottom') throw _bad(id, '固定面片须在下面');
      final folded = foldLayout(cells, order.indexOf(fp));
      if (folded == null) throw _bad(id, '标为可折，但按 layout 折叠会叠面或断开');
      for (var i = 0; i < 6; i++) {
        if (folded[i] != faces[order[i]]) {
          throw _bad(id, 'faces 与按 layout 折叠的结果不一致');
        }
      }
      String pieceAt(Map<String, String> m, String face) =>
          m.keys.firstWhere((k) => m[k] == face);
      for (final f in netFaceNames) {
        if (shapeOf[pieceAt(faces, f)] !=
            shapeOf[pieceAt(faces, netOpposite[f]!)]) {
          throw _bad(id, '相对的面形状须相同');
        }
      }
      final rawAdj = e['adjacency'];
      if (rawAdj is! Map<String, dynamic>) {
        throw _bad(id, 'adjacency 须给出 6 个面的相邻面');
      }
      for (final f in netFaceNames) {
        final list = rawAdj[f];
        if (list is! List ||
            list.length != 4 ||
            list.any((x) => x is! String || x == f || x == netOpposite[f]) ||
            list.toSet().length != 4) {
          throw _bad(id, '$f 须恰有 4 个相邻面（不含自己与相对面）');
        }
        adjacency[f] = list.cast<String>();
      }
      final rawEq = e['equivalentPlacements'] ?? const [];
      if (rawEq is! List) throw _bad(id, 'equivalentPlacements 须为数组');
      for (final q in rawEq) {
        if (q is! Map<String, dynamic>) throw _bad(id, '等价放法须是对象');
        final m = <String, String>{for (final k in q.keys) k: q[k] as String};
        if (!m.keys.toSet().containsAll(ids) ||
            m.length != 6 ||
            m.values.toSet().length != 6 ||
            !m.values.every(netFaceNames.contains) ||
            m[fp] != 'bottom') {
          throw _bad(id, '等价放法须是合法的完整放法且固定面片不动');
        }
        for (final k in m.keys) {
          if (m[k] != faces[k] &&
              shapeOf[k] != shapeOf[pieceAt(faces, m[k]!)]) {
            throw _bad(id, '等价放法只能互换形状相同的面片');
          }
        }
        equivalents.add(m);
      }
    } else {
      final rf = e['faces'];
      if (rf is Map && rf.isNotEmpty) throw _bad(id, '不能折的图不应给 faces');
      // 不能折：任取哪一格做起点都折不成盒，才是真干扰图。
      for (var r = 0; r < 6; r++) {
        if (foldLayout(cells, r) != null) {
          throw _bad(id, '标为不能折，但按 layout 其实能折成盒');
        }
      }
    }
    items.add(
      NetItem(
        id: id,
        knowledgePointId: kp,
        prompt: prompt,
        solid: solid,
        pieces: pieces,
        layout: layout,
        foldable: foldable,
        fixedPiece: fixed,
        faces: faces,
        adjacency: adjacency,
        equivalentPlacements: equivalents,
        hint: e['hint'] as String?,
      ),
    );
  }
  if (items.isEmpty) throw const FormatException('items 不能为空');
  return items;
}

int parseNetGroupSize(String source) {
  final g = (jsonDecode(source) as Map<String, dynamic>)['groupSize'];
  if (g == null) return netDefaultGroupSize;
  if (g is! int || g <= 0) throw const FormatException('groupSize 须为正整数');
  return g;
}
