import 'fish_food_round.dart';

/// 捞食材（EN-T-394 ③）：从单元 unitN.json 的 `words` 里取食物词。
/// 食物词表固定（小学教材常见食物）；不足 [minCount] 个返回 null。
const _foodWords = <String>{
  'apple',
  'banana',
  'grape',
  'orange',
  'pear',
  'peach',
  'watermelon',
  'strawberry',
  'rice',
  'noodles',
  'bread',
  'cake',
  'egg',
  'milk',
  'juice',
  'tea',
  'fish',
  'chicken',
  'beef',
  'pork',
  'meat',
  'tomato',
  'potato',
  'carrot',
  'cucumber',
  'onion',
  'cabbage',
  'beans',
  'hamburger',
  'sandwich',
  'salad',
  'soup',
  'cookie',
  'biscuit',
};

List<FoodItem>? foodItemsFromJson(
  Map<String, dynamic> json, {
  int minCount = 4,
}) {
  final seen = <String>{};
  final out = <FoodItem>[];
  for (final w in (json['words'] as List? ?? const [])) {
    final en = (w as Map)['en'] as String?;
    if (en == null || !_foodWords.contains(en) || !seen.add(en)) continue;
    out.add(FoodItem(id: en, label: en, audioId: en));
  }
  return out.length < minCount ? null : out;
}
