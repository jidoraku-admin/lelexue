/// 拼读拆分（WBS EN-T-255 ①，对标 A6）：Unit 1 每个单词的字母组合与发音一一对应。
///
/// 拆分与音标为自写的教学标注（source: 自编，依词表单词；authored_by: 英语对话），不含课本原文。
/// 多词短语与带标点的词，词间空格、标点各占一段（sound 为空），用于分色显示时原样还原。
library;

/// 一段：字母组合 [letters] 对应发音 [sound]（空表示空格或标点；'不发音' 表示该字母不发音）。
class PhonicsPart {
  const PhonicsPart(this.letters, this.sound);

  final String letters;
  final String sound;

  /// 空格或标点，不参与分色。
  bool get isSeparator => sound.isEmpty;
}

const _sp = PhonicsPart(' ', '');
const _ex = PhonicsPart('!', '');

const _good = [
  PhonicsPart('G', '/ɡ/'),
  PhonicsPart('oo', '/ʊ/'),
  PhonicsPart('d', '/d/'),
];

/// Unit 1 单词的拼读拆分，键为词表中的原词形。
const Map<String, List<PhonicsPart>> unit1Phonics = {
  'hello': [
    PhonicsPart('h', '/h/'),
    PhonicsPart('e', '/e/'),
    PhonicsPart('ll', '/l/'),
    PhonicsPart('o', '/əʊ/'),
  ],
  'hi': [PhonicsPart('h', '/h/'), PhonicsPart('i', '/aɪ/')],
  'I': [PhonicsPart('I', '/aɪ/')],
  'am': [PhonicsPart('a', '/æ/'), PhonicsPart('m', '/m/')],
  "I'm": [PhonicsPart('I', '/aɪ/'), PhonicsPart("'m", '/m/')],
  'Miss': [
    PhonicsPart('M', '/m/'),
    PhonicsPart('i', '/ɪ/'),
    PhonicsPart('ss', '/s/'),
  ],
  'what': [
    PhonicsPart('wh', '/w/'),
    PhonicsPart('a', '/ɒ/'),
    PhonicsPart('t', '/t/'),
  ],
  'is': [PhonicsPart('i', '/ɪ/'), PhonicsPart('s', '/z/')],
  "what's": [
    PhonicsPart('wh', '/w/'),
    PhonicsPart('a', '/ɒ/'),
    PhonicsPart('t', '/t/'),
    PhonicsPart("'s", '/s/'),
  ],
  'your': [PhonicsPart('y', '/j/'), PhonicsPart('our', '/ɔː/')],
  'name': [
    PhonicsPart('n', '/n/'),
    PhonicsPart('a', '/eɪ/'),
    PhonicsPart('m', '/m/'),
    PhonicsPart('e', '不发音'),
  ],
  'stand up': [
    PhonicsPart('st', '/st/'),
    PhonicsPart('a', '/æ/'),
    PhonicsPart('n', '/n/'),
    PhonicsPart('d', '/d/'),
    _sp,
    PhonicsPart('u', '/ʌ/'),
    PhonicsPart('p', '/p/'),
  ],
  'boy': [PhonicsPart('b', '/b/'), PhonicsPart('oy', '/ɔɪ/')],
  'and': [
    PhonicsPart('a', '/æ/'),
    PhonicsPart('n', '/n/'),
    PhonicsPart('d', '/d/'),
  ],
  'girl': [
    PhonicsPart('g', '/ɡ/'),
    PhonicsPart('ir', '/ɜː/'),
    PhonicsPart('l', '/l/'),
  ],
  'sit down': [
    PhonicsPart('s', '/s/'),
    PhonicsPart('i', '/ɪ/'),
    PhonicsPart('t', '/t/'),
    _sp,
    PhonicsPart('d', '/d/'),
    PhonicsPart('ow', '/aʊ/'),
    PhonicsPart('n', '/n/'),
  ],
  'Good morning!': [
    ..._good,
    _sp,
    PhonicsPart('m', '/m/'),
    PhonicsPart('or', '/ɔː/'),
    PhonicsPart('n', '/n/'),
    PhonicsPart('i', '/ɪ/'),
    PhonicsPart('ng', '/ŋ/'),
    _ex,
  ],
  'Good afternoon!': [
    ..._good,
    _sp,
    PhonicsPart('a', '/ɑː/'),
    PhonicsPart('f', '/f/'),
    PhonicsPart('t', '/t/'),
    PhonicsPart('er', '/ə/'),
    PhonicsPart('n', '/n/'),
    PhonicsPart('oo', '/uː/'),
    PhonicsPart('n', '/n/'),
    _ex,
  ],
  'Good evening!': [
    ..._good,
    _sp,
    PhonicsPart('e', '/iː/'),
    PhonicsPart('v', '/v/'),
    PhonicsPart('e', '/ə/'),
    PhonicsPart('n', '/n/'),
    PhonicsPart('i', '/ɪ/'),
    PhonicsPart('ng', '/ŋ/'),
    _ex,
  ],
  'Mr': [PhonicsPart('M', '/m/'), PhonicsPart('r', '/ɪstə/')],
  'dad': [
    PhonicsPart('d', '/d/'),
    PhonicsPart('a', '/æ/'),
    PhonicsPart('d', '/d/'),
  ],
  'Goodbye!': [
    ..._good,
    PhonicsPart('b', '/b/'),
    PhonicsPart('ye', '/aɪ/'),
    _ex,
  ],
  'Good night!': [
    ..._good,
    _sp,
    PhonicsPart('n', '/n/'),
    PhonicsPart('igh', '/aɪ/'),
    PhonicsPart('t', '/t/'),
    _ex,
  ],
  'Bye!': [PhonicsPart('B', '/b/'), PhonicsPart('ye', '/aɪ/'), _ex],
};

/// 取某词的拼读拆分；没有则返回 null。
List<PhonicsPart>? phonicsFor(String word) => unit1Phonics[word];

/// 拆分段拼回的文字应与原词完全一致（含大小写）。
bool phonicsMatches(String word, List<PhonicsPart> parts) =>
    parts.map((p) => p.letters).join() == word;
