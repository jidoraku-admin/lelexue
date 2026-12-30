import 'package:material_ui/material_ui.dart';

import '../notification/notification.dart';

/// 应用内通知列表（S-30-b）。只接收数据，不调用接口；第一版不做系统推送。
class NotificationList extends StatelessWidget {
  const NotificationList({super.key, required this.items, this.onTap});

  final List<AppNotification> items;
  final void Function(AppNotification)? onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('暂无通知'));
    return ListView(
      children: [
        for (final n in items)
          ListTile(
            leading: Icon(n.isRead ? Icons.drafts : Icons.mark_email_unread),
            title: Text(
              n.title,
              style: TextStyle(
                fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: n.body.isEmpty ? null : Text(n.body),
            onTap: onTap == null ? null : () => onTap!(n),
          ),
      ],
    );
  }
}
