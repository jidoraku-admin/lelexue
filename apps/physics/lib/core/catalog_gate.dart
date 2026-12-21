// PH-IN-26：直达页（独立运行的 main.dart）先加载课程目录再显示内容。
// 加载中显示进度；失败显示可重试按钮（目录没读到时文案也读不到，故用图标，不写死文字）。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonScaffold;

import 'catalog.dart';

class PhysicsCatalogGate extends StatefulWidget {
  const PhysicsCatalogGate({
    super.key,
    required this.child,
    this.load = _defaultLoad,
  });

  /// 目录加载完成后显示的内容。
  final Widget child;

  /// 加载目录；测试可注入失败或延迟。
  final Future<Object?> Function() load;

  static Future<Object?> _defaultLoad() => PhysicsCatalog.ensureLoaded();

  @override
  State<PhysicsCatalogGate> createState() => _PhysicsCatalogGateState();
}

class _PhysicsCatalogGateState extends State<PhysicsCatalogGate> {
  late Future<Object?> _future = _start();

  Future<Object?> _start() {
    if (PhysicsCatalog.isLoaded) return Future.value(PhysicsCatalog.current);
    return widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Object?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.done && !snap.hasError) {
          return widget.child;
        }
        return LessonScaffold(
          subject: 'physics',
          title: '',
          phase: 1,
          onClose: () => Navigator.of(context).maybePop(),
          body: Center(
            child: snap.hasError
                ? IconButton(
                    key: const Key('catalog-retry'),
                    iconSize: 48,
                    icon: const Icon(Icons.refresh),
                    onPressed: () => setState(() {
                      _future = _start();
                    }),
                  )
                : const CircularProgressIndicator(key: Key('catalog-loading')),
          ),
        );
      },
    );
  }
}
