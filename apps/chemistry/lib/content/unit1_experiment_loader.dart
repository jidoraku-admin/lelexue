import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第一单元实验交互数据（C-IN-52，实验 1-3、1-4、1-6 与探究 P21 蜡烛现象预测；0024 数据化）。
String get unit1ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit1_experiments.json');

ExperimentSet parseUnit1Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit1Experiments(AssetBundle bundle) async =>
    parseUnit1Experiments(await bundle.loadString(unit1ExperimentsAssetPath));
