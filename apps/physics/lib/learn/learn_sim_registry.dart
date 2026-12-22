// 学习屏 sim 接线（PH-IN-39 R0）：学习关里每个 simId 对应一个页面编码，
// 编码在 entry.dart 的页面注册表中登记；点「试一试」打开该页，不再出现空白页。
// 纯数据，无界面依赖，便于测试覆盖全部 simId。

/// simId → 页面注册表编码。ch01_observation 由学习屏内嵌，不在此表。
const Map<String, String> kLearnSimPages = {
  'ch02_vibration': 't1_pitch_console',
  'ch02_pitch_observation': 't1_pitch_console',
  'ch02_echo': 't1_pitch_console',
  'ch02_noise': 't1_pitch_console',
  'ch02_soundproof_workshop': 'ch02_workshop_soundproof',
  'ch03_thermometer': 't3_gauge',
  'ch03_melting_observation': 't4_curve',
  'ch03_boiling_observation': 't4_curve',
  'ch03_sublimation': 't4_state_conveyor',
  'ch03_kitchen_workshop': 'ch03_workshop_kitchen',
  'ch04_straight_light': 't2_light_path',
  'ch04_reflection_observation': 't2_light_path',
  'ch04_mirror_image_observation': 't2_light_path',
  'ch04_refraction_observation': 't2_light_path',
  'ch04_dispersion': 't2_light_path',
  'ch05_lens_concept': 't2_camera_studio',
  'ch05_lens_image_observation': 't2_camera_studio',
  'ch05_eye': 't2_camera_studio',
  'ch05_telescope_workshop': 'ch05_workshop_telescope',
  'ch06_balance': 't6_weigh',
  'ch06_density_observation': 'ch06_density_observation',
  'ch06_density_application': 't6_weigh',
};

/// 返回 simId 对应的页面编码；未登记返回 null。
String? learnSimPageCode(String simId) => kLearnSimPages[simId];
