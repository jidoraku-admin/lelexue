# MA-106 数学玩法统一结算页已接入清单

统一结算页：`apps/math/lib/build/math_settlement.dart`（共通 SettlementPanel + 「下一步」）。
乐乐按成绩换表情，星级随首次正确率，「学到了什么」用本题已有讲解，「下一步/再玩一组/回到课」按课流转。

已接入（15 个玩法页 + Unit01，均在 apps/math/lib/build/，Unit01 在 lib/unit01/）：
角卡 angle_page、条块 length_page、分块 fraction_page、凑十 sum_pick_page、运算顺序 expr_page、找角 find_angle_page、分数条拼板 fraction_ops_page、几何 geometry_page、量一量 measure_page、展开图 net_page、配对 pairing_page、数位竖式 place_value_page、刻度尺 ruler_page、方块拼放 tile_page、方块消行 line_clear_page；Unit01 基础练习/应用挑战 unit01_page。

核对（2026-12-25）：lib 下所有玩法页均已用 math_settlement；tools/ 下为工具页，不是过关玩法，不需接入。test/ma106_*.dart 共 43 项通过。

组件测试：test/ma106_settlement_test.dart、ma106_more_settlement_test.dart、ma106_rest_settlement_test.dart、ma106_tile_lc_settlement_test.dart（20 项通过）；golden：ma106_settlement_golden_test.dart。

未完成：重玩线程的真实截图验收（决定 0094）。
