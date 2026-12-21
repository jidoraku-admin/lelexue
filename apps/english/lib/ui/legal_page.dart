import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';

import '../domain/legal_document.dart';

const legalPrivacyAsset = 'assets/legal/privacy_policy.json';
const legalAgreementAsset = 'assets/legal/user_agreement.json';

const legalDraftNotice = '草稿，待法务复核';

/// 展示法务已审版本的隐私政策或用户协议（WBS 19.1）。
/// 法务正文未入库时只显示“待提供”，不自拟条款。
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.document});

  final LegalDocument document;

  static Future<LegalDocument> load(String asset) async =>
      LegalDocument.parse(await englishBundle.loadString(asset));

  @override
  Widget build(BuildContext context) {
    final ok = document.displayable;
    return Scaffold(
      appBar: AppBar(title: Text(document.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ok
            ? SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!document.publishable) const Text(legalDraftNotice),
                    Text('版本：${document.version}'),
                    const SizedBox(height: 12),
                    Text(document.body),
                  ],
                ),
              )
            : const LxEmptyState(message: '该文档的法务已审版本待提供'),
      ),
    );
  }
}

/// 读取资源并打开法务页；读取失败按“未审”处理，不展示任何条款。
Future<void> openLegal(
  BuildContext context,
  String asset, {
  Future<LegalDocument> Function(String asset)? loader,
}) async {
  LegalDocument doc;
  try {
    doc = await (loader ?? LegalPage.load)(asset);
  } catch (_) {
    doc = const LegalDocument(
      title: '法务文档',
      version: '',
      reviewed: false,
      body: '',
    );
  }
  if (!context.mounted) return;
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => LegalPage(document: doc)));
}
