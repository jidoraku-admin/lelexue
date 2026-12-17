import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第 3 单元新实验交互数据（CX-01，X3-1 现象预测；0024 数据化）。
String get unit3ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit3_experiments.json');

ExperimentSet parseUnit3Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit3Experiments(AssetBundle bundle) async =>
    parseUnit3Experiments(await bundle.loadString(unit3ExperimentsAssetPath));
