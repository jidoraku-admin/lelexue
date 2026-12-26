import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart'
    show
        Alignment,
        Border,
        BoxDecoration,
        BoxShape,
        Center,
        Color,
        Container,
        FontWeight,
        Icon,
        IconData,
        Icons,
        SizedBox,
        Text,
        TextStyle,
        Widget;

import 'package:shared/widgets/widgets.dart' show LxTheme;

import '../data/english_assets.dart';
import '../domain/learn_content.dart';
import '../domain/word_art_index.dart';

/// 单词的装饰图标。Unit 1 的词有自制插画（见 [wordIllustration]），其余词暂用图标。
const Map<String, IconData> _byWord = {
  'hello': Icons.waving_hand,
  'hi': Icons.waving_hand,
  'good morning': Icons.wb_sunny,
  'good afternoon': Icons.wb_twilight,
  'good evening': Icons.nights_stay,
  'good night': Icons.bedtime,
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
  'noodle': Icons.ramen_dining,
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
  'happy birthday': Icons.cake,
  'short': Icons.unfold_less,
  'cute': Icons.favorite,
  'bad': Icons.thumb_down,
  'good': Icons.thumb_up,
  'yes': Icons.check_circle,
  'no': Icons.cancel,
  'thank you': Icons.volunteer_activism,
  'sorry': Icons.sentiment_dissatisfied,
  'nice': Icons.sentiment_satisfied,
  'new': Icons.fiber_new,
  'look': Icons.visibility,
  'find': Icons.search,
  'buy': Icons.shopping_cart,
  'make': Icons.build,
  'share': Icons.share,
  'tomorrow': Icons.event,
  'like': Icons.favorite_border,
  'play with': Icons.sports_esports,
  'say': Icons.record_voice_over,
  'use': Icons.touch_app,
  'want': Icons.volunteer_activism,
  'have': Icons.pan_tool,
  'need': Icons.help_outline,
  'here you are': Icons.front_hand,
  "you're welcome": Icons.sentiment_satisfied_alt,
  'ok': Icons.check,
  'sure': Icons.done_all,
  'miss': Icons.school,
  'mr': Icons.school,
  'arm': Icons.sports_gymnastics,
  'help': Icons.support,
  'can': Icons.fitness_center,
  'tomatoes with eggs': Icons.dinner_dining,
  // EN-T-410：词义明确、能找到相符图标的具体词。
  'bird': Icons.flutter_dash,
  'tree': Icons.park,
  'flower': Icons.local_florist,
  'sun': Icons.wb_sunny,
  'hand': Icons.back_hand,
  'grass': Icons.grass,
  'sea': Icons.waves,
  'school': Icons.school,
  'baby': Icons.child_friendly,
  'eat': Icons.restaurant,
  'draw': Icons.draw,
  'listen': Icons.hearing,
  'smile': Icons.sentiment_satisfied_alt,
  'cut': Icons.content_cut,
  "o'clock": Icons.schedule,
  'one': Icons.looks_one,
  'two': Icons.looks_two,
  'three': Icons.looks_3,
  'four': Icons.looks_4,
  'five': Icons.looks_5,
  'six': Icons.looks_6,
};

/// 确无合适图、允许使用首字圆标的词（EN-T-410 清单）：动物/水果/家人称谓/颜色/代词/抽象词。
const Set<String> initialBadgeWords = {
  'air',
  'animal',
  'aunt',
  'banana',
  'bear',
  'black',
  'blue',
  'brother',
  'brown',
  'colour',
  'cousin',
  'duck',
  'eight',
  'elephant',
  'family',
  'farm',
  'fast',
  'father',
  'fox',
  'garden',
  'giraffe',
  'give',
  'go',
  'grandfather',
  'grandma',
  'grandmother',
  'grandpa',
  'grape',
  'green',
  'lion',
  'me',
  'monkey',
  'mother',
  'mouth',
  'nine',
  'old',
  'orange',
  'panda',
  'pet',
  'pink',
  'plant',
  'purple',
  'rabbit',
  'red',
  'seven',
  'sister',
  'some',
  'ten',
  'them',
  'tiger',
  'uncle',
  'us',
  'white',
  'year',
  'yellow',
  'zoo',
};

/// 该单词是否有专门图标（占位的随机图标不算）。看图选词只用有专门图标的词。
bool hasDedicatedIcon(String en) {
  final key = en.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
  return _byWord.containsKey(key);
}

/// 专门图标；没有则返回 null（EN-T-408：不再配通用图标，改用首字圆标）。
IconData? wordIcon(String en) {
  final key = en.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
  return _byWord[key];
}

/// 没有合适图时的首字圆标。
Widget wordInitialBadge(String en, {required double size, Color? color}) {
  final t = en.trim();
  final letter = t.isEmpty ? '?' : t.substring(0, 1).toUpperCase();
  final c = color ?? const Color(0xFF6750A4);
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: c.withValues(alpha: 0.15),
      border: Border.all(color: c, width: size / 24 + 1),
    ),
    child: Text(
      letter,
      style: TextStyle(
        fontFamily: LxTheme.fontFamily,
        fontSize: size * 0.5,
        fontWeight: FontWeight.bold,
        color: c,
      ),
    ),
  );
}

Widget _plain(String en, double size, Color? color) {
  final i = wordIcon(en);
  return i == null
      ? wordInitialBadge(en, size: size, color: color)
      : Icon(i, size: size, color: color);
}

String _norm(String en) =>
    en.toLowerCase().replaceAll(RegExp(r"[!?.,']"), '').trim();

/// 该单词的自制插画资源路径（EN-T-253；EN-T-288 起取自已读入的 PEP 讲解卡数据）；没有则返回 null。
String? wordIllustration(String en) {
  final key = _norm(en);
  return learnIllustrationWhere((w) => _norm(w) == key);
}

/// 游戏页用的配图路径：先取已读入讲解卡里的插画，没读入时按插画索引找 assets/art/pep/words。
String? wordArtOrIllustration(String en) =>
    wordIllustration(en) ?? wordArtAssetFor(en);

/// 游戏里需要把易混词（如 arm 与 hand）分清的配图：优先用 assets/art/pep/words 的插画，
/// 没有插画再退回 [wordPicture]。插画由英语资源包读取（游戏页由 Navigator 压入，拿不到入口外的资源包）。
Widget wordArtPicture(String en, {required double size, Color? color}) {
  final asset = wordArtOrIllustration(en);
  if (asset == null) return wordPicture(en, size: size, color: color);
  return SvgPicture.asset(
    asset,
    bundle: englishBundle,
    width: size,
    height: size,
    placeholderBuilder: (_) => SizedBox(width: size, height: size),
    errorBuilder: (_, _, _) => wordPicture(en, size: size, color: color),
  );
}

/// 单词配图：有插画用插画，没有则退回通用图标。
Widget wordPicture(String en, {required double size, Color? color}) {
  final asset = wordIllustration(en);
  if (asset == null) {
    // 讲解卡没读入时，用 assets/art/pep/words 的自制插画，不再显示首字圆标（EN-T-503：棕色等词曾配字母占位）。
    final art = hasDedicatedIcon(en) ? null : wordArtAssetFor(en);
    if (art == null) return _plain(en, size, color);
    return SvgPicture.asset(
      art,
      bundle: englishBundle,
      width: size,
      height: size,
      placeholderBuilder: (_) => SizedBox(width: size, height: size),
      errorBuilder: (_, _, _) => _plain(en, size, color),
    );
  }
  // 插画加载失败时退回通用图标，题干卡片不留空白（EN-T-324）。
  Widget icon() => _plain(en, size, color);
  return SvgPicture.asset(bundle: englishBundle, 
    asset,
    width: size,
    height: size,
    placeholderBuilder: (_) => SizedBox(
      width: size,
      height: size,
      child: Center(child: icon()),
    ),
    errorBuilder: (_, _, _) => icon(),
  );
}
