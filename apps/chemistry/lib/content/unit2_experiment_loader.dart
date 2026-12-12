import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';

/// 第 2 单元新实验交互数据（CX-01，X2-2 现象预测；0024 数据化）。
const String unit2ExperimentsAssetPath =
    'assets/data/chemistry_unit2_experiments.json';

ExperimentSet parseUnit2Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit2Experiments(AssetBundle bundle) async =>
    parseUnit2Experiments(await bundle.loadString(unit2ExperimentsAssetPath));
