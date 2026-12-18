// 目录加载门（PH-IN-26）：先加载课程目录再显示子页面；加载中显示进度，失败显示可重试提示。
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'common_texts.dart';

class CatalogGate extends StatefulWidget {
  const CatalogGate({super.key, required this.child, this.load = _defaultLoad});

  final Widget child;

  /// 加载目录；测试可注入失败或延迟。
  final Future<void> Function() load;

  static Future<void> _defaultLoad() => PhysicsCatalog.ensureLoaded();

  @override
  State<CatalogGate> createState() => _CatalogGateState();
}

class _CatalogGateState extends State<CatalogGate> {
  late Future<void> _future = _start();

  Future<void> _start() {
    if (PhysicsCatalog.isLoaded) return Future.value();
    return widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.child;
        }
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CommonText('catalogLoadFailed'),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('catalog-retry'),
                        onPressed: () => setState(() {
                          _future = _start();
                        }),
                        child: const CommonText('catalogRetry'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
