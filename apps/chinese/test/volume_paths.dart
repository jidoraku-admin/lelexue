import 'package:lelexue_chinese/data/asset_paths.dart';

/// 测试读册数据的统一路径（CH-69-e，T7）：换版本、换册只改缺省册编码这一处，
/// 各测试不再各自写死 `assets/tongbian/g3a`。
const String testVolumeDir =
    'assets/$defaultChineseEdition/$defaultChineseVolume';

/// 册级采集数据（docs/data）路径，同样随缺省册编码变化（CH-69-e verify 测试）。
const String testDocsDataDir = '../../docs/data';
const String testCharListsPath =
    '$testDocsDataDir/chinese-$defaultChineseVolume-char-lists.json';
const String testUnit1CharsPath =
    '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-chars.json';

/// 第 2–8 单元剧情采集数据（CH-69-e verify 测试，文件名不含册编码）。
const String testStoryU2U8Path = '$testDocsDataDir/chinese-story-u2-u8.json';
