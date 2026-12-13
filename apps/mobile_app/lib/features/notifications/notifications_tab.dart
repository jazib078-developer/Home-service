import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../app/session_controller.dart';
import '../../shared/widgets/empty_state_card.dart';

class NotificationsAndAccountTab extends StatelessWidget {
  const NotificationsAndAccountTab({super.key});

  Future<void> _editProfileDialog(BuildContext context, AppUser user) async {
    final nameCtrl = TextEditingController(text: user.fullName);
    final addressCtrl = TextEditingController(text: user.defaultAddress);
    final cityCtrl = TextEditingController(text: user.city);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cityCtrl,
              decoration: const InputDecoration(labelText: 'City'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Default Address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && context.mounted) {
      try {
        await context.read<SessionController>().updateProfile(
              fullName: nameCtrl.text,
              city: cityCtrl.text,
              defaultAddress: addressCtrl.text,
            );
      } on DomainException catch (err) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err.message)),
          );
        }
      }
    }

    nameCtrl.dispose();
    addressCtrl.dispose();
    cityCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final user = session.currentUser;
    if (user == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.navy,
                      child: Text(
                        user.fullName.isNotEmpty
                            ? user.fullName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${user.phone.localFormatted} · ${user.role.displayLabel}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit profile',
                      onPressed: () => _editProfileDialog(context, user),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
                if (user.defaultAddress.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Address: ${user.defaultAddress}, ${user.city}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => session.signOut(),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'NOTIFICATIONS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<AppNotification>>(
          stream: session.backend.notifications.watchUserNotifications(user.id),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = snapshot.data!;
            if (items.isEmpty) {
              return const EmptyStateCard(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications yet',
                subtitle: 'Booking updates and verification alerts will appear here.',
              );
            }

            return Column(
              children: [
                for (final item in items) ...[
                  Card(
                    color: item.isRead
                        ? AppColors.surface
                        : AppColors.infoSoft.withValues(alpha: 0.45),
                    child: ListTile(
                      leading: Icon(
                        item.isRead
                            ? Icons.notifications_none_rounded
                            : Icons.notifications_active_rounded,
                        color: item.isRead ? AppColors.textMuted : AppColors.navy,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight:
                              item.isRead ? FontWeight.w600 : FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.body, style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('dd MMM, hh:mm a').format(item.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onTap: item.isRead
                          ? null
                          : () => session.backend.notifications.markAsRead(item.id),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
