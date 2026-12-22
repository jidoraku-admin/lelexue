import 'package:flutter/services.dart' show AssetBundle;

import 'experiment_models.dart';
import 'chemistry_edition.dart';

/// 第 5 单元实验交互数据（C-IN-46，实验 5-1、5-2 称量现象预测；0024 数据化）。
String get unit5ExperimentsAssetPath =>
    chemistryAssetPath('data/chemistry_unit5_experiments.json');

ExperimentSet parseUnit5Experiments(String raw) => parseExperimentSet(raw);

Future<ExperimentSet> loadUnit5Experiments(AssetBundle bundle) async =>
    parseUnit5Experiments(await bundle.loadString(unit5ExperimentsAssetPath));
