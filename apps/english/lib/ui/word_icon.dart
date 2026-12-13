import 'package:material_ui/material_ui.dart' show IconData, Icons;

/// 单词的装饰图标。目前还没有每个单词的插画，先用图标代替；有插画后替换这里即可。
const Map<String, IconData> _byWord = {
  'hello': Icons.waving_hand,
  'hi': Icons.waving_hand,
  'good morning': Icons.wb_sunny,
  'good afternoon': Icons.wb_twilight,
  'good evening': Icons.nights_stay,
  'good night': Icons.bedtime,
  'goodbye': Icons.directions_walk,
  'bye': Icons.directions_walk,
  'name': Icons.badge,
  'i': Icons.person,
  'you': Icons.person_outline,
  'ruler': Icons.straighten,
  'pencil': Icons.edit,
  'pen': Icons.create,
  'eraser': Icons.cleaning_services,
  'schoolbag': Icons.backpack,
  'ball': Icons.sports_soccer,
  'kite': Icons.air,
  'doll': Icons.child_care,
  'bike': Icons.pedal_bike,
  'cat': Icons.pets,
  'dog': Icons.pets,
  'boy': Icons.boy,
  'girl': Icons.girl,
  'crayon': Icons.brush,
  'pencil box': Icons.inventory_2,
  'bus': Icons.directions_bus,
  'gift': Icons.card_giftcard,
  'toy': Icons.toys,
  'jigsaw': Icons.extension,
  'face': Icons.face,
  'eye': Icons.visibility,
  'ear': Icons.hearing,
  'milk': Icons.local_drink,
  'water': Icons.water_drop,
  'tea': Icons.emoji_food_beverage,
  'apple': Icons.apple,
  'ice cream': Icons.icecream,
  'cake': Icons.cake,
  'bread': Icons.bakery_dining,
  'rice': Icons.rice_bowl,
  'soup': Icons.soup_kitchen,
  'egg': Icons.egg,
  'fish': Icons.set_meal,
  'dinner': Icons.dinner_dining,
  'sharpener': Icons.content_cut,
  'hair': Icons.face_3,
  'nose': Icons.face_retouching_natural,
  'mouth': Icons.sentiment_very_satisfied,
  'juice': Icons.local_bar,
  'cola': Icons.sports_bar,
  'banana': Icons.lunch_dining,
  'orange': Icons.circle,
  'grape': Icons.bubble_chart,
  'lemon': Icons.light_mode,
  'candy': Icons.cookie,
  'noodle': Icons.ramen_dining,
  'chicken': Icons.egg_alt,
  'tomato': Icons.local_pizza,
  'potato': Icons.eco,
  'mum': Icons.woman,
  'dad': Icons.man,
  'friend': Icons.people,
  'drink': Icons.local_cafe,
  'fruit': Icons.local_grocery_store,
  'food': Icons.restaurant,
  'vegetable': Icons.grass,
  'tall': Icons.height,
  'long': Icons.straighten,
  'big': Icons.zoom_out_map,
  'small': Icons.zoom_in_map,
  'hungry': Icons.restaurant_menu,
  'stand up': Icons.accessibility_new,
  'sit down': Icons.event_seat,
  'happy birthday!': Icons.cake,
  'tomatoes with eggs': Icons.dinner_dining,
};

const List<IconData> _fallback = [
  Icons.star,
  Icons.auto_awesome,
  Icons.favorite,
  Icons.emoji_objects,
];

/// 该单词是否有专门图标（占位的随机图标不算）。看图选词只用有专门图标的词。
bool hasDedicatedIcon(String en) {
  final key = en.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
  return _byWord.containsKey(key);
}

/// 找不到专门图标时，按单词稳定地挑一个，保证同一个词每次都一样。
IconData wordIcon(String en) {
  final key = en.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
  return _byWord[key] ?? _fallback[key.hashCode.abs() % _fallback.length];
}
