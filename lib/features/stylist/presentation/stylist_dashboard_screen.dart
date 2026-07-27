import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../bookings/data/booking_repository.dart';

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
            onPressed: () => context.push('/profile'),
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
          final bookings = ref.watch(salonBookingsProvider(salonId));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Listing status: $status'),
                    if (status != 'published')
                      ElevatedButton(
                        onPressed: () => context.push('/stylist/payment'),
                        child: const Text('Publish'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => context.push('/stylist/listing'),
                child: const Text('Edit listing'),
              ),
              const SizedBox(height: 12),
              const Text('Booking Requests',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              bookings.when(
                data: (list) => Column(
                  children: list
                      .map((b) => Card(
                            child: ListTile(
                              title: Text('${b.date.toLocal()}'.split(' ').first),
                              subtitle: Text('${b.timeSlot} · ${b.status}'),
                              trailing: b.status == 'pending'
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.check,
                                              color: AppColors.accent),
                                          onPressed: () => ref
                                              .read(bookingRepositoryProvider)
                                              .updateStatus(
                                                  b.id, 'confirmed'),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close,
                                              color: Colors.redAccent),
                                          onPressed: () => ref
                                              .read(bookingRepositoryProvider)
                                              .updateStatus(
                                                  b.id, 'cancelled'),
                                        ),
                                      ],
                                    )
                                  : null,
                            ),
                          ))
                      .toList(),
                ),
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load dashboard: $e')),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("You haven't created a listing yet.",
              style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onCreate,
            child: const Text('Create Listing'),
          ),
        ],
      ),
    );
  }
}
