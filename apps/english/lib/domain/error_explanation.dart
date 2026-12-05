/// 错因讲解（WBS 7.4，英语-107）。
///
/// 依据 docs/product/english-features.md §2 第 4 条：答错时显示「规则 + 正确用法 + 本题错在哪里」。
/// 内容为预先写好的文字（决定 0017），按错误类型选择，不在运行时生成；本文件只定义数据结构，
/// 具体内容由 WBS 7.5 提供。
library;

/// 错误类型。
enum ErrorKind { spelling, wordChoice, grammar, meaning, listening, other }

/// 一条错因讲解：规则、正确用法、本题错因，三段都必须非空。
class ErrorExplanation {
  ErrorExplanation({
    required this.kind,
    required this.rule,
    required this.correctUsage,
    required this.whyWrong,
  }) {
    if (rule.trim().isEmpty ||
        correctUsage.trim().isEmpty ||
        whyWrong.trim().isEmpty) {
      throw ArgumentError('错因讲解的规则、正确用法、本题错因都不能为空');
    }
  }

  final ErrorKind kind;
  final String rule;
  final String correctUsage;
  final String whyWrong;
}

/// 预写错因库：按错误类型取讲解，取不到时返回 null（界面不显示讲解卡，不报错）。
class ErrorExplanationBank {
  const ErrorExplanationBank(this._byKind);

  final Map<ErrorKind, ErrorExplanation> _byKind;

  ErrorExplanation? lookup(ErrorKind kind) => _byKind[kind];
}
