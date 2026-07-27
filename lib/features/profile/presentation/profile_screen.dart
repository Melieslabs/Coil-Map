import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/app_user.dart';
import '../../../widgets/floating_nav.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final isConsumer = user.valueOrNull?.role == UserRole.consumer;
    final appBar = AppBar(title: const Text('Profile'));

    final body = user.when(
      data: (u) => ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16,
            isConsumer ? kFloatingNavHeight + kFloatingNavBottomMargin + 24 : 16),
        children: [
          Text(u?.fullName ?? 'Unknown',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(u?.email ?? '', style: const TextStyle(color: AppColors.textMuted)),
          Text('Role: ${u?.role.name ?? '-'}',
              style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/login');
            },
            child: const Text('Log out'),
          ),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );

    // Stylists reach this screen via a plain icon button in their
    // dashboard's app bar (see stylist_dashboard_screen.dart) — they don't
    // get the floating nav, since it routes into consumer-only tabs.
    if (!isConsumer) {
      return Scaffold(appBar: appBar, body: body);
    }

    return ConsumerScaffold(appBar: appBar, currentIndex: 2, body: body);
  }
}

