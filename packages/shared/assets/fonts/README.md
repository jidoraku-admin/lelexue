# 中文字体子集（Noto Sans SC）

- 来源：Google Fonts 的 Noto Sans SC v41（Regular 400、Bold 700），SIL Open Font License 1.1（见 OFL.txt）。
- 子集：GB2312 全部 7445 字符，加上截至 2026-12-20 仓库 apps/、packages/ 中 .dart/.json/.arb/.yaml 用到的全部字符，加上 ASCII、Latin-1、常用标点（U+2000–206F）、CJK 标点（U+3000–303F）、全角字符（U+FF00–FFEF）。保留全部 OpenType 特性。
- 生成命令：`pyftsubset <原字体>.ttf --text-file=chars.txt --unicodes="U+0020-007E,U+00A0-00FF,U+2000-206F,U+3000-303F,U+FF00-FFEF" --layout-features='*'`
- 用途：S-56-a。网页版不再从 Google CDN 取回退字体（中国大陆访问不到，汉字显示为方框）。
- 已接入：pubspec.yaml 的 flutter.fonts 登记为 NotoSansSC，LxTheme.theme() 默认 fontFamily 为 packages/shared/NotoSansSC。
- 以后新增的生僻字如果不在子集里，需要重新生成子集。
- S-56-b 补字：音标（U+0252 等 5 个）、上标 U+2070–207F、下标 U+2080–208E 取自 DejaVu Sans（Bitstream Vera 许可，可再分发），缩放到 1000 upem 并入两个子集；脚本 `packages/shared/tool/add_fallback_glyphs.py`。包体增量：Regular +3.3KB、Bold +3.3KB。仍缺的偏旁与生僻字（如 U+2E88、U+4E37）需 Noto Sans SC 完整字体，见 `test/widgets/lx_font_coverage_test.dart` 的 `_knownGaps`。
- S-56-b 再补：箭头 U+2194、U+2195、U+2B06、U+2B07（同取自 DejaVu Sans），包体各增约 1.1KB；⏩ U+23E9 与键帽 U+20E3 DejaVu 也没有，仍在 `_knownGaps`。
- S-56-c：覆盖测试扩到各科与共享 lib 下 .dart 界面字符串（含 → ⇌ ↑ ↓ △ ≈ ≠ × ÷ ° ℃、希腊字母），实测除 U+9FFF（语文区间上界，不显示）外全部在自带字体内，无需补字、包体无增量。拦截 gstatic/googleapis 的 Playwright 实测云端槽不能 flutter build web，仍待 jidoraku02 发布后做。
