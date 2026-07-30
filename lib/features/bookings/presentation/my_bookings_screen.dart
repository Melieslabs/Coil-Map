import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../data/booking_repository.dart';
import '../domain/booking.dart';
import '../../../widgets/floating_nav.dart';
import '../../../widgets/animated_entry.dart';
import '../../../widgets/skeleton.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(myBookingsProvider);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async => ref.invalidate(myBookingsProvider),
        child: bookings.when(
          data: (list) {
            final upcoming = list.where((b) => !b.date.isBefore(now)).toList();
            final past = list.where((b) => b.date.isBefore(now)).toList();
            var i = 0;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16,
                  kFloatingNavHeight + kFloatingNavBottomMargin + 24),
              children: [
                const _SectionLabel('Upcoming'),
                const SizedBox(height: 10),
                if (upcoming.isEmpty)
                  const _EmptyState(text: 'No upcoming bookings.')
                else
                  ...upcoming.map((b) => AnimatedEntry(
                        delay: Duration(milliseconds: 50 * (i++).clamp(0, 8)),
                        child: _BookingTile(booking: b),
                      )),
                const SizedBox(height: 28),
                const _SectionLabel('Past'),
                const SizedBox(height: 10),
                if (past.isEmpty)
                  const _EmptyState(text: 'No past bookings.')
                else
                  ...past.map((b) => AnimatedEntry(
                        delay: Duration(milliseconds: 50 * (i++).clamp(0, 8)),
                        child: _BookingTile(booking: b),
                      )),
              ],
            );
          },
          loading: () => Skeleton(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16,
                  kFloatingNavHeight + kFloatingNavBottomMargin + 24),
              itemCount: 4,
              itemBuilder: (_, __) => const _SkeletonBookingTile(),
            ),
          ),
          error: (e, _) => Center(child: Text('Failed to load bookings: $e')),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold));
  }
}

class _EmptyState extends StatelessWidget {
  final String text;
  const _EmptyState({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: AppColors.textMuted));
  }
}

class _SkeletonBookingTile extends StatelessWidget {
  const _SkeletonBookingTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 44, height: 44, radius: 22),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 14),
                SizedBox(height: 6),
                SkeletonBox(width: 80, height: 12),
              ],
            ),
          ),
          SkeletonBox(width: 60, height: 22, radius: 12),
        ],
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Booking booking;
  const _BookingTile({required this.booking});

  ({Color color, IconData icon}) get _statusStyle {
    switch (booking.status.toString().toLowerCase()) {
      case 'confirmed':
        return (color: AppColors.accent, icon: Icons.check_circle);
      case 'cancelled':
        return (color: Colors.redAccent, icon: Icons.cancel);
      default: // pending
        return (color: AppColors.textMuted, icon: Icons.schedule);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _statusStyle;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: status.color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: FaIcon(FontAwesomeIcons.calendarCheck,
                size: 16, color: status.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat.yMMMd().format(booking.date),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(booking.timeSlot,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: status.color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              booking.status.toString(),
              style: TextStyle(
                color: status.color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
