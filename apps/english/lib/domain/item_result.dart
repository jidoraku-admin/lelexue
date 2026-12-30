/// 一个词或句子的首答结果（EN-T-802）：游戏结算时随成绩一起回传，
/// 供外层按知识点记录首答。
class ItemResult {
  const ItemResult(this.text, {required this.firstTry});

  /// 词或句子的英文。
  final String text;

  /// 第一次作答就对（没答错、没用提示）。
  final bool firstTry;

  @override
  bool operator ==(Object other) =>
      other is ItemResult && other.text == text && other.firstTry == firstTry;

  @override
  int get hashCode => Object.hash(text, firstTry);

  @override
  String toString() => 'ItemResult($text, $firstTry)';
}
