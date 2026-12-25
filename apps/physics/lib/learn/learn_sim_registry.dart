// 学习屏 sim 接线注册表（PH-IN-39 R0）：simId → 嵌入页种类，未登记或未实现时显示说明而不是空白。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxEmptyState;

import '../ch01_observation.dart';
import '../ch01_observation_page.dart';
import '../ch02_pitch_observation_page.dart';
import '../ch03_boiling_observation_page.dart';
import '../ch03_melting_observation.dart';
import '../ch03_melting_observation_page.dart';
import '../ch04_mirror_image_observation.dart';
import '../ch04_mirror_image_observation_page.dart';
import '../ch04_reflection_observation.dart';
import '../ch04_refraction_observation.dart';
import 'learn_sim_ch01.dart';
import 'learn_sim_refraction.dart';
import 'learn_sim_lens.dart';
import 'learn_sim_density.dart';
import 'learn_sim_thermometer.dart';
import 'learn_sim_vibration.dart';
import 'learn_sim_dispersion.dart';
import 'learn_sim_echo.dart';
import 'learn_sim_lens_concept.dart';
import 'learn_sim_eye.dart';
import 'learn_sim_telescope.dart';
import 'learn_sim_noise.dart';
import 'learn_sim_balance.dart';
import 'learn_sim_sublimation.dart';
import 'learn_sim_density_app.dart';
import 'learn_sim_soundproof.dart';
import 'learn_sim_kitchen.dart';
import '../ch06_density_observation.dart';
import '../ch05_lens_image_observation.dart';
import '../ch04_reflection_observation_page.dart';
import '../ch04_straight_light_observation.dart';
import '../ch04_straight_light_observation_page.dart';
import '../core/physics_assets.dart';

const Set<String> kLearnSimPageKinds = {
  'ch01_observation',
  'ch01_ruler',
  'ch01_frame',
  'ch01_speed_compare',
  'ch02_pitch',
  'ch02_vibration',
  'ch02_workshop',
  'ch02_echo',
  'ch05_lens_concept',
  'ch05_eye',
  'ch05_telescope',
  'ch02_noise',
  'ch03_melting',
  'ch03_boiling',
  'ch03_workshop',
  'ch03_thermometer',
  'ch04_dispersion',
  'ch04_straight',
  'ch04_reflection',
  'ch04_mirror',
  'ch04_refraction',
  'ch05_lens_image',
  'ch05_workshop',
  'ch06_density',
  'ch06_balance',
  'ch03_sublimation',
  'ch06_density_application',
  'ch02_soundproof',
  'ch03_kitchen',
  't3_gauge',
  't1_frame',
  'static_note',
};

/// 已有只读嵌入实现的 pageKind；其余登记项必须标 placeholder，随实现递减。
const Set<String> kLearnSimImplemented = {
  'ch01_observation',
  'ch01_ruler',
  'ch01_frame',
  'ch01_speed_compare',
  'ch02_pitch',
  'ch02_vibration',
  'ch02_echo',
  'ch05_lens_concept',
  'ch05_eye',
  'ch05_telescope',
  'ch02_noise',
  'ch03_melting',
  'ch03_boiling',
  'ch03_thermometer',
  'ch04_dispersion',
  'ch04_straight',
  'ch04_reflection',
  'ch04_mirror',
  'ch04_refraction',
  'ch05_lens_image',
  'ch06_density',
  'ch06_balance',
  'ch03_sublimation',
  'ch06_density_application',
  'ch02_soundproof',
  'ch03_kitchen',
};

const List<String> learnSimTextKeys = ['simPlaceholder', 'simLoadFailed'];

class LearnSimEntry {
  const LearnSimEntry({
    required this.simId,
    required this.pageKind,
    required this.dataFile,
    this.placeholder = false,
    this.initialParams = const {},
    this.hintKey,
  });
  final String simId;
  final String pageKind;
  final String dataFile;
  final bool placeholder;
  final Map<String, num> initialParams;
  final String? hintKey;
}

class LearnSimRegistry {
  const LearnSimRegistry(this.entries, this.texts);
  final List<LearnSimEntry> entries;
  final Map<String, String> texts;

  LearnSimEntry? find(String simId) {
    for (final e in entries) {
      if (e.simId == simId) return e;
    }
    return null;
  }
}

LearnSimRegistry parseLearnSimRegistry(String source) {
  final root = jsonDecode(source);
  if (root is! Map) throw const FormatException('注册表须为对象');
  final rawTexts = root['texts'];
  if (rawTexts is! Map) throw const FormatException('缺 texts');
  final texts = <String, String>{};
  rawTexts.forEach((k, v) {
    if (v is String && v.isNotEmpty) texts['$k'] = v;
  });
  for (final k in learnSimTextKeys) {
    final v = rawTexts[k];
    if (v is! String || v.isEmpty) throw FormatException('缺文案键 $k');
    texts[k] = v;
  }
  final raw = root['entries'];
  if (raw is! List) throw const FormatException('缺 entries');
  final seen = <String>{};
  final out = <LearnSimEntry>[];
  for (final r in raw) {
    if (r is! Map) throw const FormatException('登记项须为对象');
    String need(String k) {
      final v = r[k];
      if (v is! String || v.isEmpty) throw FormatException('登记项缺字段 $k');
      return v;
    }

    final id = need('simId');
    final kind = need('pageKind');
    final file = need('dataFile');
    if (!seen.add(id)) throw FormatException('simId 重复：$id');
    if (!kLearnSimPageKinds.contains(kind)) {
      throw FormatException('未知 pageKind：$kind');
    }
    final params = <String, num>{};
    final p = r['initialParams'];
    if (p is Map) {
      p.forEach((k, v) {
        if (v is! num) throw FormatException('initialParams.$k 须为数字');
        params['$k'] = v;
      });
    }
    out.add(
      LearnSimEntry(
        simId: id,
        pageKind: kind,
        dataFile: file,
        placeholder: r['placeholder'] == true,
        initialParams: params,
        hintKey: r['hintKey'] as String?,
      ),
    );
  }
  return LearnSimRegistry(out, texts);
}

/// 按注册表返回学习屏演示；找不到或未实现时给说明文字，绝不返回空占位。
Widget buildLearnSim(String simId, {String? source}) =>
    _LearnSimLoader(simId: simId, source: source);

class _LearnSimLoader extends StatelessWidget {
  const _LearnSimLoader({required this.simId, this.source});
  final String simId;
  final String? source;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearnSimRegistry>(
      future: source != null
          ? Future.sync(() => parseLearnSimRegistry(source!))
          : loadPhysicsString(physicsData('learn_sim_registry.json'))
                .then(parseLearnSimRegistry),
      builder: (context, snap) {
        if (snap.hasError) {
          return LxEmptyState(
            key: Key('learn-sim-$simId'),
            message: '演示读取失败，可直接看下一屏。',
          );
        }
        final reg = snap.data;
        if (reg == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final e = reg.find(simId);
        if (e != null && e.pageKind == 'static_note') {
          return LxEmptyState(
            key: Key('learn-sim-$simId'),
            message: reg.texts[e.hintKey] ?? reg.texts['simPlaceholder']!,
          );
        }
        if (e == null || !kLearnSimImplemented.contains(e.pageKind)) {
          return LxEmptyState(
            key: Key('learn-sim-$simId'),
            message: reg.texts['simPlaceholder']!,
          );
        }
        return KeyedSubtree(
          key: Key('learn-sim-$simId'),
          child: e.pageKind == 'ch01_ruler'
              ? LearnRulerSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch01_frame'
              ? LearnFrameSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch01_speed_compare'
              ? LearnSpeedCompareSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch02_pitch'
              ? const Ch02PitchObservationPage(embedded: true)
              : e.pageKind == 'ch03_boiling'
              ? const Ch03BoilingObservationPage(embedded: true)
              : e.pageKind == 'ch04_reflection'
              ? _EmbeddedReflection(
                  file: e.dataFile,
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch04_mirror'
              ? _EmbeddedMirror(
                  file: e.dataFile,
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch04_refraction'
              ? _EmbeddedRefraction(
                  file: e.dataFile,
                  hint: reg.texts[e.hintKey] ?? '',
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch05_lens_image'
              ? _EmbeddedLens(
                  file: e.dataFile,
                  hint: reg.texts[e.hintKey] ?? '',
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch02_vibration'
              ? LearnVibrationSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch05_lens_concept'
              ? LearnLensConceptSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch05_eye'
              ? LearnEyeSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch06_balance'
              ? LearnBalanceSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch03_sublimation'
              ? LearnSublimationSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch06_density_application'
              ? LearnDensityAppSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch02_soundproof'
              ? LearnSoundproofSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch03_kitchen'
              ? LearnKitchenSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch02_noise'
              ? LearnNoiseSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch05_telescope'
              ? LearnTelescopeSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch02_echo'
              ? LearnEchoSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch04_dispersion'
              ? LearnDispersionSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch03_thermometer'
              ? LearnThermometerSim(hint: reg.texts[e.hintKey] ?? '')
              : e.pageKind == 'ch06_density'
              ? _EmbeddedDensity(
                  file: e.dataFile,
                  hint: reg.texts[e.hintKey] ?? '',
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch04_straight'
              ? _EmbeddedStraight(
                  file: e.dataFile,
                  failText: reg.texts['simLoadFailed']!,
                )
              : e.pageKind == 'ch03_melting'
              ? _EmbeddedMelting(
                  file: e.dataFile,
                  failText: reg.texts['simLoadFailed']!,
                )
              : _EmbeddedObservation(
                  file: e.dataFile,
                  failText: reg.texts['simLoadFailed']!,
                ),
        );
      },
    );
  }
}

class _EmbeddedObservation extends StatelessWidget {
  const _EmbeddedObservation({required this.file, required this.failText});
  final String file;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<ObservationScenario>, Map<String, dynamic>)>(
      future: loadPhysicsString(physicsData(file))
          .then((s) => (parseObservationScenarios(s), parseObservationUi(s))),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Ch01ObservationPage(
          scenario: d.$1.first,
          ui: d.$2,
          embedded: true,
        );
      },
    );
  }
}

class _EmbeddedStraight extends StatelessWidget {
  const _EmbeddedStraight({required this.file, required this.failText});
  final String file;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<LightScenario>, Map<String, dynamic>)>(
      future: loadPhysicsString(physicsData(file))
          .then((s) => (parseLightScenarios(s), parseObservationUi(s))),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Ch04StraightLightObservationPage(
          scenario: d.$1.first,
          ui: d.$2,
          embedded: true,
        );
      },
    );
  }
}

class _EmbeddedReflection extends StatelessWidget {
  const _EmbeddedReflection({required this.file, required this.failText});
  final String file;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ReflectionData>(
      future: loadPhysicsString(physicsData(file)).then(parseReflectionData),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Ch04ReflectionObservationPage(data: d, embedded: true);
      },
    );
  }
}

class _EmbeddedMirror extends StatelessWidget {
  const _EmbeddedMirror({required this.file, required this.failText});
  final String file;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MirrorData>(
      future: loadPhysicsString(physicsData(file)).then(parseMirrorData),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Ch04MirrorImageObservationPage(data: d, embedded: true);
      },
    );
  }
}

class _EmbeddedRefraction extends StatelessWidget {
  const _EmbeddedRefraction({
    required this.file,
    required this.hint,
    required this.failText,
  });
  final String file;
  final String hint;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RefractionData>(
      future: loadPhysicsString(physicsData(file)).then(parseRefractionData),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return LearnRefractionSim(data: d, hint: hint);
      },
    );
  }
}

class _EmbeddedMelting extends StatelessWidget {
  const _EmbeddedMelting({required this.file, required this.failText});
  final String file;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<MeltCurve>, Map<String, dynamic>)>(
      future: loadPhysicsString(physicsData(file)).then(
        (s) => (
          parseMeltCurves(s),
          (jsonDecode(s) as Map<String, dynamic>)['ui'] as Map<String, dynamic>,
        ),
      ),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return Ch03MeltingObservationPage(
          curve: d.$1.first,
          ui: d.$2,
          embedded: true,
        );
      },
    );
  }
}

class _EmbeddedLens extends StatelessWidget {
  const _EmbeddedLens({
    required this.file,
    required this.hint,
    required this.failText,
  });
  final String file;
  final String hint;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LensData>(
      future: loadPhysicsString(physicsData(file)).then(parseLensData),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return LearnLensSim(data: d, hint: hint);
      },
    );
  }
}

class _EmbeddedDensity extends StatelessWidget {
  const _EmbeddedDensity({
    required this.file,
    required this.hint,
    required this.failText,
  });
  final String file;
  final String hint;
  final String failText;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DensityData>(
      future: loadPhysicsString(physicsData(file)).then(parseDensityData),
      builder: (context, snap) {
        if (snap.hasError) return LxEmptyState(message: failText);
        final d = snap.data;
        if (d == null) return const Center(child: CircularProgressIndicator());
        return LearnDensitySim(data: d, hint: hint);
      },
    );
  }
}
