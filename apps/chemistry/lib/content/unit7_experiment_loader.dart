import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第 7 单元新实验交互数据（CX-01，X7-1 变量控制、X7-3 现象预测；0024 数据化）。
String get unit7ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit7_experiments.json');

ExperimentSet parseUnit7Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit7Experiments(AssetBundle bundle) async =>
    parseUnit7Experiments(await bundle.loadString(unit7ExperimentsAssetPath));
