/// 当前使用的教材版本数据目录（决定 0082：版本是数据层，换版本只改这里的目录名与数据）。
/// 数据路径：assets/data/<版本>/、assets/learn/<版本>/。
/// 置空表示读旧结构（assets/data/、assets/learn/），仅供尚未改为 PEP 数据的测试使用，EN-T-273 清理后删除。
String englishEditionDir = 'pep';

/// 在 [base]（如 assets/data）下拼上版本目录。
String englishEditionBase(String base) =>
    englishEditionDir.isEmpty ? base : '$base/$englishEditionDir';
