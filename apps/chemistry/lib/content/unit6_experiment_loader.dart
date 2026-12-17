import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第 6 单元新实验交互数据（CX-01，X6-1 现象预测；0024 数据化）。
String get unit6ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit6_experiments.json');

ExperimentSet parseUnit6Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit6Experiments(AssetBundle bundle) async =>
    parseUnit6Experiments(await bundle.loadString(unit6ExperimentsAssetPath));
