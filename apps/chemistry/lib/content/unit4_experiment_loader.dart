import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第 4 单元新实验交互数据（CX-01，X4-3 现象预测、X4-1 找错；0024 数据化）。
String get unit4ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit4_experiments.json');

ExperimentSet parseUnit4Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit4Experiments(AssetBundle bundle) async =>
    parseUnit4Experiments(await bundle.loadString(unit4ExperimentsAssetPath));
