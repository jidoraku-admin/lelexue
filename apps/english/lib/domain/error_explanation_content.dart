/// 错因内容（WBS 7.5，英语-107）：Unit 1 问候主题的预写讲解，按错误类型选择（决定 0017，不用 AI）。
///
/// 文字为原创，不以教材原文为底本。每种错误类型一条，规则、正确用法、本题错因三段齐全。
library;

import 'error_explanation.dart';

/// Unit 1 预写错因库，覆盖 [ErrorKind] 的全部取值。
final ErrorExplanationBank unit1ErrorExplanationBank = ErrorExplanationBank({
  ErrorKind.spelling: ErrorExplanation(
    kind: ErrorKind.spelling,
    rule: '单词的字母顺序要一个一个对：Hello 是 H-e-l-l-o，中间有两个 l。',
    correctUsage: "Hello, I'm Mike.",
    whyWrong: '你拼的单词少了或错了字母，读音相近但拼写不对，再对照一遍字母。',
  ),
  ErrorKind.wordChoice: ErrorExplanation(
    kind: ErrorKind.wordChoice,
    rule: '问候要看时间：早上 Good morning，下午 Good afternoon，晚上见面 Good evening，睡前道别 Good night。',
    correctUsage: 'Good morning, Miss Li.',
    whyWrong: '你选的词和题目里的时间或场合对不上，先看清现在是什么时候。',
  ),
  ErrorKind.grammar: ErrorExplanation(
    kind: ErrorKind.grammar,
    rule: "介绍自己用 I'm + 名字；问别人名字用 What's your name?，回答时名字放在 I'm 后面。",
    correctUsage: "What's your name? — I'm Amy.",
    whyWrong: '句子里词的顺序或形式不对，对照 I\'m + 名字 的结构重新排一遍。',
  ),
  ErrorKind.meaning: ErrorExplanation(
    kind: ErrorKind.meaning,
    rule: 'Hello 和 Hi 用来打招呼，Goodbye 和 Bye 用来告别，意思不能互换。',
    correctUsage: 'Hi, Amy! … Bye, Amy!',
    whyWrong: '你选的意思和这个词的作用不一致，想一想这是见面时说，还是分开时说。',
  ),
  ErrorKind.listening: ErrorExplanation(
    kind: ErrorKind.listening,
    rule: '听音时抓住开头的词：Good 后面的时间词、Hi 与 Hello 的开头音，常常决定答案。',
    correctUsage: '听到 morning 的读音时，选 morning。',
    whyWrong: '你听到的词和选的不是同一个，可以点重听，再留意开头和结尾的音。',
  ),
  ErrorKind.other: ErrorExplanation(
    kind: ErrorKind.other,
    rule: '先读题，再找题目里的关键词：是谁、什么时候、要说什么。',
    correctUsage: "Hello, I'm Mike. What's your name?",
    whyWrong: '这道题的答案和题目要求不一致，回到题目，把关键词再找一遍。',
  ),
});
