# 全仓库禁止依赖 Google 地址（S-76-f）

依据：PR #6954（物理 TextPainter 未指定字体，大陆连不上 Google 字体时画布文字全不显示）。

## 1. 扫描测试（已接入 PR 检查）

文件：`packages/shared/test/font/no_google_dependency_test.dart`。改动 packages/shared 时 pr-flutter-checks 会跑全部包，所以此测试在 PR 检查内。

- 扫 `apps/*/lib`、`packages/*/lib` 全部 dart：每个 `TextPainter(` 配平括号内必须含 `fontFamily`（或 `LxTheme.`、`textStyle`、`copyWith`），否则红。
- 扫全部 pubspec.yaml 与 lib：出现 `google_fonts`、`fonts.googleapis.com`、`fonts.gstatic.com`、`www.gstatic.com`、`googleusercontent.com`（非注释行）即红。
- 他科尚未修的旧写法登记在测试里的 `_pendingFix`（文件 → 允许数量）。修好后必须同时从清单删除（清单里已合规的文件会让测试失败），所以清单只减不增。

### 当前清单（2026-12-26，11 处，待各科修）

| 科目 | 文件（允许数量） |
| --- | --- |
| 化学 | apps/chemistry/lib/slices/f01_build/formula_build_run_page.dart（1）、recipe/recipe_gas_bench.dart（1）、recipe/recipe_bench.dart（3）、recipe/recipe_co2_bench.dart（1）、recipe/recipe_water_bench.dart（1）、recipe/recipe_burn_bench.dart（1）、phenomenon/phenomenon_bench.dart（1）、experiment/spot_figures.dart（1） |
| 英语 | apps/english/lib/ui/match_clear_page.dart（1） |

以测试里的 `_pendingFix` 为唯一依据（化学 8 个文件共 10 处、英语 1 个文件 1 处，合计 11 处；数学已无遗留）。

修法：`TextStyle(fontFamily: LxTheme.fontFamily, ...)`。WBS 原列的 block_scene.dart、particle_table.dart 已在 main 上修好，已不在清单。

## 2. 打包产物检查

沿用 `scripts/web/check_external_requests.py <构建产物目录>`（S-68-f）。

## 3. 断 Google 实测（待做）

需要 `flutter build web` 与 Playwright 真浏览器，云端槽无法执行，留待能构建网页的环境：断开 `*.google.com`、`*.googleapis.com`、`*.gstatic.com` 后打开 hub 五科各一课，核对文字与图标完整、无请求挂起，结果追加到本节。
