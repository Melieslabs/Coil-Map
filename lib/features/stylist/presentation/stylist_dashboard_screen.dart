import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../bookings/data/booking_repository.dart';
import '../../salons/data/salon_repository.dart' show salonServicesProvider;
import '../../../widgets/animated_entry.dart';
import '../../../widgets/skeleton.dart';

/// Fetches the current stylist's own salon row (owner_id = auth.uid()),
/// or null if they haven't created a listing yet.
final myStylistSalonProvider = FutureProvider.autoDispose((ref) async {
  ref.watch(authStateProvider); // rebuild on sign-in/out
  final client = ref.watch(supabaseProvider);
  final ownerId = client.auth.currentUser?.id;
  if (ownerId == null) return null;
  return client
      .from('salons')
      .select()
      .eq('owner_id', ownerId)
      .maybeSingle();
});

class StylistDashboardScreen extends ConsumerWidget {
  const StylistDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salon = ref.watch(myStylistSalonProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: () => context.push('/stylist/profile'),
          ),
        ],
      ),
      body: salon.when(
        data: (row) {
          if (row == null) {
            return _EmptyState(
              onCreate: () => context.push('/stylist/listing'),
            );
          }
          final status = row['listing_status'] as String;
          final salonId = row['id'] as String;
          final coverUrl = row['cover_image_url'] as String?;
          final name = row['name'] as String? ?? 'Your salon';
          final bookings = ref.watch(salonBookingsProvider(salonId));
          final services = ref.watch(salonServicesProvider(salonId));

          return RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              ref.invalidate(myStylistSalonProvider);
              ref.invalidate(salonBookingsProvider(salonId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SalonHeaderCard(
                  name: name,
                  coverUrl: coverUrl,
                  status: status,
                  onEdit: () => context.push('/stylist/listing'),
                ),
                if (status != 'published') ...[
                  const SizedBox(height: 16),
                  _PublishBanner(
                    status: status,
                    onPublish: () => context.push('/stylist/payment'),
                  ),
                ],
                const SizedBox(height: 20),
                bookings.when(
                  data: (list) {
                    final pending =
                        list.where((b) => b.status == 'pending').length;
                    final confirmed =
                        list.where((b) => b.status == 'confirmed').length;
                    return Row(
                      children: [
                        Expanded(
                            child: _StatCard(
                                label: 'Pending',
                                value: '$pending',
                                icon: Icons.hourglass_top_rounded)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _StatCard(
                                label: 'Confirmed',
                                value: '$confirmed',
                                icon: Icons.event_available_rounded)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _StatCard(
                                label: 'Total',
                                value: '${list.length}',
                                icon: Icons.calendar_month_rounded)),
                      ],
                    );
                  },
                  loading: () => Skeleton(
                    child: Row(
                      children: List.generate(
                        3,
                        (i) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 2 ? 12 : 0),
                            child: const SkeletonBox(
                                height: 72, radius: AppRadius.card),
                          ),
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),
                const Text('Booking Requests',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                bookings.when(
                  data: (list) {
                    if (list.isEmpty) {
                      return const _NoBookingsYet();
                    }
                    final serviceNames = services.valueOrNull
                            ?.fold<Map<String, String>>({}, (map, s) {
                          map[s.id] = s.name;
                          return map;
                        }) ??
                        const {};
                    return Column(
                      children: [
                        for (var i = 0; i < list.length; i++)
                          AnimatedEntry(
                            delay: Duration(milliseconds: 50 * (i > 8 ? 8 : i)),
                            child: _BookingCard(
                              serviceName:
                                  serviceNames[list[i].serviceId] ?? 'Service',
                              date: list[i].date,
                              timeSlot: list[i].timeSlot,
                              status: list[i].status,
                              onAccept: () => ref
                                  .read(bookingRepositoryProvider)
                                  .updateStatus(list[i].id, 'confirmed'),
                              onDecline: () => ref
                                  .read(bookingRepositoryProvider)
                                  .updateStatus(list[i].id, 'cancelled'),
                            ),
                          ),
                      ],
                    );
                  },
                  loading: () => Skeleton(
                    child: Column(
                      children: List.generate(
                        3,
                        (_) => const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child:
                              SkeletonBox(height: 76, radius: AppRadius.card),
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => Text('$e',
                      style: const TextStyle(color: Colors.redAccent)),
                ),
              ],
            ),
          );
        },
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            const Skeleton(
              child: SkeletonBox(height: 160, radius: AppRadius.card),
            ),
            const SizedBox(height: 20),
            Skeleton(
              child: Row(
                children: List.generate(
                  3,
                  (i) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 2 ? 12 : 0),
                      child: const SkeletonBox(height: 76, radius: AppRadius.card),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Skeleton(
              child: Column(
                children: List.generate(
                  3,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: SkeletonBox(height: 76, radius: AppRadius.card),
                  ),
                ),
              ),
            ),
          ],
        ),
        error: (e, _) => Center(child: Text('Failed to load dashboard: $e')),
      ),
    );
  }
}

class _SalonHeaderCard extends StatelessWidget {
  final String name;
  final String? coverUrl;
  final String status;
  final VoidCallback onEdit;

  const _SalonHeaderCard({
    required this.name,
    required this.coverUrl,
    required this.status,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Stack(
        children: [
          Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              image: coverUrl != null
                  ? DecorationImage(
                      image: NetworkImage(coverUrl!), fit: BoxFit.cover)
                  : null,
            ),
            child: coverUrl == null
                ? const Center(
                    child: Icon(Icons.storefront_rounded,
                        size: 48, color: AppColors.textMuted))
                : null,
          ),
          // Scrim so text stays legible over any cover photo.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.75),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(status: status),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.black45,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.edit_rounded,
                    color: Colors.white, size: 20),
                tooltip: 'Edit listing',
                onPressed: onEdit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'published' => ('Published', const Color(0xFF3DDC84)),
      'pending_payment' => ('Pending payment', AppColors.accent),
      _ => ('Draft', AppColors.textMuted),
    };
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _PublishBanner extends StatelessWidget {
  final String status;
  final VoidCallback onPublish;
  const _PublishBanner({required this.status, required this.onPublish});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.accent.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_off_rounded, color: AppColors.accent),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "You're not visible in customer search yet.",
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(onPressed: onPublish, child: const Text('Publish')),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatCard(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label,
              style:
                  const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final String serviceName;
  final DateTime date;
  final String timeSlot;
  final String status;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _BookingCard({
    required this.serviceName,
    required this.date,
    required this.timeSlot,
    required this.status,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(DateFormat('MMM').format(date).toUpperCase(),
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
                Text('${date.day}',
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(serviceName,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(timeSlot,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          if (status == 'pending')
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PillButton(
                  icon: Icons.check,
                  color: AppColors.accent,
                  onTap: onAccept,
                ),
                const SizedBox(width: 8),
                _PillButton(
                  icon: Icons.close,
                  color: Colors.redAccent,
                  onTap: onDecline,
                ),
              ],
            )
          else
            _StatusChip(status: status == 'confirmed' ? 'published' : status),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _PillButton(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.15),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}

class _NoBookingsYet extends StatelessWidget {
  const _NoBookingsYet();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: const Column(
        children: [
          Icon(Icons.inbox_rounded, color: AppColors.textMuted, size: 32),
          SizedBox(height: 8),
          Text('No booking requests yet',
              style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.storefront_rounded,
                  color: AppColors.accent, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('No listing yet',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text(
              'Create your salon listing to start showing up in customer search.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onCreate,
              child: const Text('Create Listing'),
            ),
          ],
        ),
      ),
    );
  }
}