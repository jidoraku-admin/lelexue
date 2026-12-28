import 'dart:math';

import 'package:shared/game_kit/game_kit.dart' as kit;

import 'game_kit_bridge.dart' show EnglishKitScorer;

/// 选项字母代入后会变成另一个真单词的词形（重玩复验见到的 net、sin、dock、beg 等），选项里要避开。
const spellSpotOptionRealWords = {
  'did',
  'rec',
  'titer',
  'dox',
  'con',
  'nile',
  'nine',
  'sox',
  'air',
  'baby',
  'bear',
  'big',
  'bog',
  'bug',
  'boar',
  'can',
  'cat',
  'cut',
  'cute',
  'dad',
  'dig',
  'dog',
  'dug',
  'draw',
  'eat',
  'eyes',
  'fast',
  'farm',
  'firm',
  'form',
  'give',
  'grade',
  'grape',
  'grass',
  'gripe',
  'grope',
  'hand',
  'hard',
  'have',
  'help',
  'hind',
  'hive',
  'hold',
  'like',
  'lion',
  'make',
  'mum',
  'mike',
  'name',
  'need',
  'new',
  'none',
  'now',
  'old',
  'one',
  'pink',
  'punk',
  'pet',
  'pen',
  'pin',
  'red',
  'ref',
  'sax',
  'say',
  'sea',
  'sin',
  'six',
  'soy',
  'some',
  'sun',
  'tall',
  'ten',
  'them',
  'tree',
  'two',
  'white',
  'year',
  'yes',
  'zoo',
  'net',
  'dock',
  'beg',
  'pat',
  'pan',
  'bad',
  'bed',
  'bag',
  'den',
  'tan',
  'tin',
  'bat',
  'bet',
  'bit',
  'but',
  'cap',
  'cup',
  'cop',
  'cot',
  'hat',
  'hit',
  'hot',
  'hut',
  'hug',
  'hen',
  'leg',
  'log',
  'lip',
  'lap',
  'mat',
  'men',
  'met',
  'mug',
  'nod',
  'nut',
  'not',
  'pig',
  'pot',
  'rat',
  'rid',
  'rug',
  'run',
  'sat',
  'set',
  'sit',
  'son',
  'top',
  'tip',
  'tap',
  'van',
  'wet',
  'win',
  'zip',
  'duck',
  'deck',
  'luck',
  'lock',
  'rock',
  'sock',
  'neck',
};

/// 儿童不宜的词形：任何情况下都不能当选项或错形（重玩复验见到 dick、sex 等）。
const spellSpotNeverWords = {
  'dick',
  'sex',
  'ass',
  'tit',
  'tits',
  'hell',
  'damn',
  'gay',
  'nike',
  'sexy',
  'poo',
  'pee',
  'sux',
  'cnt',
  'cnte',
  'cnut',
  'cunt',
  'cote',
  'reg',
  'nina',
  'grandqa',
  'sucks',
  'suck',
  'butt',
  'fart',
  'crap',
  'slut',
  'sox',
};

/// 一道找拼写错题：一个词被换掉一个字母，点出错的那个字母位置。
class SpellSpotItem {
  SpellSpotItem({
    required this.id,
    required this.word,
    required this.shown,
    this.zh = '',
  }) : wrongIndex = _diff(word, shown);

  /// 中文释义（EN-T-479：题干图下面写出来，帮孩子认词）。
  final String zh;

  final String id;

  /// 正确拼写。
  final String word;

  /// 展示的错误拼写（与 [word] 等长、恰有一个字母不同）。
  final String shown;

  /// 错字母的位置。
  final int wrongIndex;

  /// 改正时三选一的字母（EN-T-646、EN-T-678）：正确字母，加两个同类的干扰字母。
  /// 干扰字母不含屏幕上已经错写的那个（否则孩子一眼排除它，等于二选一），
  /// 也不会让词变成另一个真单词；顺序按词固定。
  List<String> get options {
    final right = word[wrongIndex], bad = shown[wrongIndex];
    const vowels = 'aeiou', consonants = 'bcdfghjklmnpqrstvwxyz';
    final base = vowels.contains(right) ? vowels : consonants;
    // 同类字母避不开真词时，再用不容易成词的 y、w（元音位）或 q/x/z（辅音位）补。
    final pool = base + (vowels.contains(right) ? 'yw' : 'qxz');
    final start = word.codeUnits.fold<int>(0, (a, b) => a + b) % base.length;
    final distractors = <String>[];
    // 先避开错写字母和会成真词的字母；元音只有 5 个，不够时再放宽（先放宽错写字母，最后才放宽真词，因为真词会让正确答案有两个）。
    for (var level = 0; level < 3 && distractors.length < 2; level++) {
      for (var step = 0; step < pool.length && distractors.length < 2; step++) {
        final c = pool[(start + step) % pool.length];
        if (c == right || distractors.contains(c)) continue;
        if (level < 1 && c == bad) continue;
        final form =
            word.substring(0, wrongIndex) + c + word.substring(wrongIndex + 1);
        if (spellSpotNeverWords.contains(form)) continue;
        if (level < 2 && spellSpotOptionRealWords.contains(form)) continue;
        distractors.add(c);
      }
    }
    final list = [right, ...distractors];
    final shift = word.length % list.length;
    return [...list.skip(shift), ...list.take(shift)];
  }

  /// 「三个拼法选哪个拼对了」的三个候选（正确拼法、屏幕上的错形、再一个错形），顺序按词固定。
  /// 再一个错形用改正选项里的干扰字母换出，不会成真词。
  List<String> get pickForms {
    final bad = shown[wrongIndex];
    final other = options.firstWhere(
      (c) => c != word[wrongIndex] && c != bad,
      orElse: () => options.last,
    );
    final third =
        word.substring(0, wrongIndex) + other + word.substring(wrongIndex + 1);
    final list = <String>[word, shown];
    if (third != word && third != shown) list.add(third);
    final shift =
        (word.codeUnits.fold<int>(0, (a, b) => a + b) + 1) % list.length;
    return [...list.skip(shift), ...list.take(shift)];
  }

  static int _diff(String a, String b) {
    if (a.length != b.length) throw ArgumentError('长度需相同');
    final idx = <int>[];
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) idx.add(i);
    }
    if (idx.length != 1) throw ArgumentError('必须恰有一个字母不同');
    return idx.single;
  }
}

enum SpotMove { right, wrong, ignored }

/// 找拼写错一局（EN-T-394 ④）：纯 Dart。
/// 点对错字母即改正并前进；点错只提示，不扣分、不限时、不会输。默认 5 题。
class SpellSpotRound {
  SpellSpotRound({
    required List<SpellSpotItem> items,
    int questions = 5,
    int seed = 0,
  }) {
    if (items.isEmpty || questions < 1) throw ArgumentError('参数不合法');
    if (items.map((e) => e.id).toSet().length != items.length) {
      throw ArgumentError('题目 id 重复');
    }
    final list = [...items]..shuffle(Random(seed));
    seedForPicks = seed * 7 + 3;
    queue = List.unmodifiable(list.take(min(questions, list.length)));
  }

  late final List<SpellSpotItem> queue;
  late final int seedForPicks;

  /// 第几题换成「三个拼法选哪个拼对了」（0 起；一局够长才换，第一题永远是找错字母）。
  /// 玩法有变化：找字母、改字母之外，再有两题直接认出正确拼法。
  /// 位置按种子随机（不总在第 3、6 题）：两题不相邻，都不在第 1 题。
  late final Set<int> pickPositions = _pickPositions();

  Set<int> _pickPositions() {
    if (queue.length < 6) return const {};
    final rnd = Random(seedForPicks);
    final first = 1 + rnd.nextInt(queue.length - 3); // 1..len-3
    final lo = first + 2, hi = queue.length - 1; // 第二题与第一题至少隔一题
    if (lo > hi) return {first};
    final second = lo + rnd.nextInt(hi - lo + 1);
    return {first, second};
  }

  bool isPickAt(int pos) => pickPositions.contains(pos);
  final List<String> learned = [];
  final EnglishKitScorer scorer = EnglishKitScorer();
  int misses = 0;
  int _pos = 0;

  int get total => queue.length;
  int get done => _pos;
  bool get isFinished => _pos >= queue.length;
  SpellSpotItem? get current => isFinished ? null : queue[_pos];

  /// 提示：错字母位置。
  int? get hint => current?.wrongIndex;

  SpotMove tap(int index) {
    final it = current;
    if (it == null || index < 0 || index >= it.shown.length) {
      return SpotMove.ignored;
    }
    if (index != it.wrongIndex) {
      misses++;
      return SpotMove.wrong;
    }
    learned.add(it.word);
    scorer.call(kit.GameAnswer(itemId: it.id, correct: true, durationMs: 0));
    _pos++;
    return SpotMove.right;
  }
}

/// 错形（或选项代入后的词形）是不是真单词或儿童不宜词：是就不能用。
bool spellSpotIsWordForm(String form) =>
    spellSpotNeverWords.contains(form) ||
    spellSpotOptionRealWords.contains(form);
