import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../data/booking_repository.dart';
import '../domain/booking.dart';
import '../../../widgets/floating_nav.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(myBookingsProvider);
    final now = DateTime.now();

    return ConsumerScaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      currentIndex: 1,
      body: bookings.when(
        data: (list) {
          final upcoming = list.where((b) => !b.date.isBefore(now)).toList();
          final past = list.where((b) => b.date.isBefore(now)).toList();
          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, kFloatingNavHeight + kFloatingNavBottomMargin + 24),
            children: [
              const Text('Upcoming',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (upcoming.isEmpty)
                const Text('No upcoming bookings.',
                    style: TextStyle(color: AppColors.textMuted)),
              ...upcoming.map((b) => _BookingTile(booking: b)),
              const SizedBox(height: 24),
              const Text('Past',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (past.isEmpty)
                const Text('No past bookings.',
                    style: TextStyle(color: AppColors.textMuted)),
              ...past.map((b) => _BookingTile(booking: b)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load bookings: $e')),
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Booking booking;
  const _BookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(DateFormat.yMMMd().format(booking.date)),
        subtitle: Text('${booking.timeSlot} · ${booking.status}'),
      ),
    );
  }
}
