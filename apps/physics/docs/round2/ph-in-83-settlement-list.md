# PH-IN-83 统一结算页已接入清单（2026-12-25 盘点，基线 main `9e239dcd2`）

盘点方法：`apps/physics/lib` 下所有 StatefulWidget/StatelessWidget 文件，逐个检查是否引用 `PhysicsSettlement`（统一结算页）。结论：所有玩法页均已引用；未引用的只有讲解与回看页（learn_page、knowledge_album_page、story_film_page、concept_player）以及数据、组件文件，它们没有过关页。

已接入的 43 个文件（`lib/` 下路径）：

- ch01_boss_page.dart、ch01_lab_puzzle.dart、ch01_observation_page.dart
- ch02_boss_page.dart、ch02_pitch_observation_page.dart、ch02_workshop_soundproof_page.dart
- ch03_boiling_observation_page.dart、ch03_boss_page.dart、ch03_melting_observation_page.dart、ch03_melting_series_page.dart、ch03_sublimation_page.dart、ch03_temperature_page.dart、ch03_workshop_kitchen_page.dart
- ch04_boss_page.dart、ch04_mirror_aim_page.dart、ch04_mirror_image_observation_page.dart、ch04_mirror_image_series_page.dart、ch04_reflection_observation_page.dart、ch04_refraction_series_page.dart、ch04_straight_light_observation_page.dart、ch04_straight_light_series_page.dart
- ch05_boss_page.dart、ch05_lens_concept_page.dart、ch05_lens_image_observation_page.dart、ch05_workshop_telescope_page.dart
- ch06_boss_page.dart、ch06_density_observation_page.dart
- choice_level_page.dart、main.dart、p2_speed_page.dart、p3_uniform_page.dart、p4_frame_drag_page.dart、p4_frame_page.dart
- review/review_page.dart
- templates/t1_param/frame_window_page.dart、pitch_console_page.dart、speed_track_page.dart
- templates/t2_light/camera_studio_page.dart、t2_light_page.dart
- templates/t3_gauge/t3_gauge_page.dart
- templates/t4_curve/state_conveyor_page.dart、t4_curve_page.dart
- templates/t6_weigh/t6_weigh_page.dart

尚待：按决定 0094，由审核泳道实际玩到结算页并附截图；本清单不改功能，不含学生数据。

## 结算页截图索引（供 0094 审核实玩核对，12-25）

`apps/physics/test/goldens/` 下已有的结算页截图：

- ph_in_83_：boiling、ch01_observation、density、framewindow、gauge、lens、light、melting、mirror_aim、mirror、pitch、refraction、speedtrack、state_conveyor、weigh（均为 `_settlement.png`）
- ph_in_85_：boss、p3_uniform、pitch（`_settlement.png`）
- ph_in_81_ruler_settlement.png（刻度尺读数）

清单中其余玩法（如各章 Boss、工坊、复习页）靠「走到结算页能看到乐乐、星级、下一步」的组件测试覆盖，暂无 golden 截图；审核泳道实玩时若发现缺图再提出，本行补。
