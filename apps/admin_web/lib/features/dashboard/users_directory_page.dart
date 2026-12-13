import 'package:flutter/material.dart';
import 'package:home_service_core/home_service_core.dart';
import 'package:provider/provider.dart';

import '../../app/admin_session.dart';
import '../../app/admin_theme.dart';

class UsersDirectoryPage extends StatefulWidget {
  const UsersDirectoryPage({super.key});

  @override
  State<UsersDirectoryPage> createState() => _UsersDirectoryPageState();
}

class _UsersDirectoryPageState extends State<UsersDirectoryPage> {
  late Future<List<AppUser>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _usersFuture =
        context.read<AdminSessionController>().backend.auth.listAllUsers();
  }

  Future<void> _toggleBlock(AppUser user) async {
    try {
      await context
          .read<AdminSessionController>()
          .backend
          .auth
          .setUserBlocked(userId: user.id, isBlocked: !user.isBlocked);
      setState(_reload);
    } on DomainException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registered Users',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'View customers and workers across the platform.',
                      style: TextStyle(color: AdminColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => setState(_reload),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<AppUser>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final users = snapshot.data!;
                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          '${user.fullName} · ${user.role.displayLabel}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${user.phone.localFormatted} · ${user.city}'
                          '${user.defaultAddress.isEmpty ? '' : ' · ${user.defaultAddress}'}',
                        ),
                        trailing: user.role == UserRole.admin
                            ? const Chip(label: Text('Admin'))
                            : TextButton(
                                onPressed: () => _toggleBlock(user),
                                style: TextButton.styleFrom(
                                  foregroundColor: user.isBlocked
                                      ? AdminColors.success
                                      : AdminColors.danger,
                                ),
                                child: Text(user.isBlocked ? 'Unblock' : 'Block'),
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
