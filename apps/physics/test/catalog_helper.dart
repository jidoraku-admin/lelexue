import 'dart:io';

import 'package:lelexue_physics/core/lessons.dart';

/// 测试用：从 assets 读取默认册目录（与 App 同一入口，不写死版本与课本内容）。
Future<PhysicsCatalog> loadTestCatalog() =>
    loadPhysicsCatalog(read: (asset) async => File(asset).readAsStringSync());
