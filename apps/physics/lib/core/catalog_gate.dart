// 直达页先加载目录（PH-IN-26）：目录加载完成前不构建依赖目录的页面。
import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'common_texts.dart';

/// 启动时先加载 [PhysicsCatalog]：加载中显示进度，失败显示可重试提示，成功后构建 [builder]。
class CatalogGate extends StatefulWidget {
  const CatalogGate({
    super.key,
    required this.builder,
    this.load = _defaultLoad,
  });

  final WidgetBuilder builder;
  final Future<void> Function() load;

  static Future<void> _defaultLoad() => PhysicsCatalog.ensureLoaded();

  @override
  State<CatalogGate> createState() => _CatalogGateState();
}

class _CatalogGateState extends State<CatalogGate> {
  late Future<void> _future = widget.load();

  void _retry() {
    final f = widget.load();
    setState(() {
      _future = f;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (PhysicsCatalog.isLoaded) return widget.builder(context);
    return FutureBuilder<void>(
      future: _future,
      builder: (context, s) {
        if (s.connectionState == ConnectionState.done && !s.hasError) {
          return widget.builder(context);
        }
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: s.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CommonText('catalogLoadFailed'),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('catalog-retry'),
                        onPressed: _retry,
                        child: const CommonText('retry'),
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
