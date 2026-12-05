import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../domain/legal_document.dart';

const legalPrivacyAsset = 'assets/legal/privacy_policy.json';
const legalAgreementAsset = 'assets/legal/user_agreement.json';

/// 展示法务已审版本的隐私政策或用户协议（WBS 19.1）。
/// 法务正文未入库时只显示“待提供”，不自拟条款。
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.document});

  final LegalDocument document;

  static Future<LegalDocument> load(String asset) async =>
      LegalDocument.parse(await rootBundle.loadString(asset));

  @override
  Widget build(BuildContext context) {
    final ok = document.publishable;
    return Scaffold(
      appBar: AppBar(title: Text(document.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ok
            ? SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('版本：${document.version}'),
                    const SizedBox(height: 12),
                    Text(document.body),
                  ],
                ),
              )
            : const Center(child: Text('该文档的法务已审版本待提供')),
      ),
    );
  }
}
