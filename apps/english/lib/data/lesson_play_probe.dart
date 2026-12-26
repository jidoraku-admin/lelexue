import 'dart:convert';

import '../domain/fish_food_adapter.dart';
import 'english_assets.dart';

/// 课里「练」入口的可玩性探测（EN-T-392①）：
/// 返回本单元没有数据的游戏编号，入口按钮灰掉并写「敬请期待」。
const _unitDataFiles = {
  'listen_place': 'listen_place.json',
  'shop_stall': 'shop_stall.json',
  'dialogue_play': 'dialogue_play.json',
  'sentence_tap': 'sentence_tap.json',
  'match_clear': 'match_clear.json',
};

/// 课本小活动（EN-T-511）：数据在 textbook_activities.json 的 `units.<unit>.<活动>`。
const _activityIds = {'listen_do', 'count_parts', 'odd_even'};

Future<Set<String>> unavailableLessonGames(
  String assetPath,
  Iterable<String> ids,
) async {
  final slash = assetPath.lastIndexOf('/');
  final dir = assetPath.substring(0, slash + 1);
  final unitKey = assetPath.substring(slash + 1).replaceAll('.json', '');
  final out = <String>{};
  for (final id in ids.toSet()) {
    final file = _unitDataFiles[id];
    var ok = true;
    try {
      if (file != null) {
        final j = jsonDecode(await englishBundle.loadString('$dir$file'));
        final u = (j as Map)['units'];
        final unit = u is Map ? u[unitKey] : null;
        ok = unit is Map && unit.isNotEmpty;
      } else if (_activityIds.contains(id)) {
        final j = jsonDecode(
          await englishBundle.loadString('${dir}textbook_activities.json'),
        );
        final u = (j as Map)['units'];
        final unit = u is Map ? u[unitKey] : null;
        final act = unit is Map ? unit[id] : null;
        ok = act is Map && (act['questions'] as List? ?? const []).isNotEmpty;
      } else if (id == 'fish_food') {
        final j = jsonDecode(await englishBundle.loadString(assetPath));
        ok = foodItemsFromJson(j as Map<String, dynamic>) != null;
      }
    } catch (_) {
      ok = false;
    }
    if (!ok) out.add(id);
  }
  return out;
}
