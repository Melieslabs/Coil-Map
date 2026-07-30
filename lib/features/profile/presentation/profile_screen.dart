import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/app_user.dart';
import '../../../widgets/floating_nav.dart';
import '../../../widgets/skeleton.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final isConsumer = user.valueOrNull?.role == UserRole.consumer;
    final appBar = AppBar(title: const Text('Profile'));

    final body = user.when(
      data: (u) => ListView(
        padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            isConsumer
                ? kFloatingNavHeight + kFloatingNavBottomMargin + 24
                : 16),
        children: [
          _ProfileHeader(user: u),
          const SizedBox(height: 24),
          const _SectionLabel('Quick actions'),
          const SizedBox(height: 8),
          if (isConsumer)
            _ActionTile(
              icon: FontAwesomeIcons.calendarDays,
              label: 'My Bookings',
              onTap: () => context.go('/bookings'),
            )
          else
            _ActionTile(
              icon: FontAwesomeIcons.store,
              label: 'Salon Dashboard',
              onTap: () => context.go('/stylist'),
            ),
          const SizedBox(height: 24),
          const _SectionLabel('Settings'),
          const SizedBox(height: 8),
          _ActionTile(
            icon: FontAwesomeIcons.userPen,
            label: 'Edit Profile',
            onTap: () => context
                .push(isConsumer ? '/profile/edit' : '/stylist/profile/edit'),
          ),
          _ActionTile(
            icon: FontAwesomeIcons.bell,
            label: 'Notifications',
            onTap: () {
              // TODO: no notification preferences stored yet.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notifications — coming soon')),
              );
            },
          ),
          _ActionTile(
            icon: FontAwesomeIcons.circleInfo,
            label: 'About CoilMap',
            trailingText: 'v1.0.0',
            onTap: () {},
          ),
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/login');
            },
            child: const Text('Log out'),
          ),
        ],
      ),
      loading: () => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Skeleton(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Row(
                children: [
                  SkeletonBox(width: 64, height: 64, radius: 32),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 120, height: 16),
                        SizedBox(height: 8),
                        SkeletonBox(width: 160, height: 12),
                        SizedBox(height: 10),
                        SkeletonBox(width: 70, height: 18, radius: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Skeleton(
            child: Column(
              children: List.generate(
                3,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: SkeletonBox(height: 52, radius: AppRadius.card),
                ),
              ),
            ),
          ),
        ],
      ),
      error: (e, _) => Center(child: Text('$e')),
    );
    return Scaffold(appBar: appBar, body: body);
  }
}

class _ProfileHeader extends StatelessWidget {
  final AppUser? user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName ?? 'Unknown';
    final initials = name.trim().isEmpty
        ? '?'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w[0])
            .join()
            .toUpperCase();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.accent,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(user?.email ?? '',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user?.role.name ?? '-',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final String? trailingText;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                FaIcon(icon, size: 16, color: AppColors.textPrimary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(label, style: const TextStyle(fontSize: 14)),
                ),
                if (trailingText != null)
                  Text(trailingText!,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(width: 6),
                const FaIcon(FontAwesomeIcons.chevronRight,
                    size: 12, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
