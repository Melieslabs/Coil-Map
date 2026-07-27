import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/theme/app_theme.dart';
import '../../salons/data/salon_repository.dart';
import '../data/booking_repository.dart';

// Fixed slots for v1 — no real-time availability sync, per spec.
const _timeSlots = [
  '9:00 AM', '10:00 AM', '11:00 AM',
  '1:00 PM', '2:00 PM', '3:00 PM', '4:00 PM',
];

class BookingScreen extends ConsumerStatefulWidget {
  final String salonId;
  const BookingScreen({super.key, required this.salonId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  DateTime _selectedDay = DateTime.now();
  String? _selectedSlot;
  String? _selectedServiceId;
  bool _submitting = false;

  Future<void> _confirm() async {
    if (_selectedServiceId == null || _selectedSlot == null) return;
    setState(() => _submitting = true);
    try {
      await ref.read(bookingRepositoryProvider).createBooking(
            salonId: widget.salonId,
            serviceId: _selectedServiceId!,
            date: _selectedDay,
            timeSlot: _selectedSlot!,
          );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Booking requested.')));
        context.go('/bookings');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Booking failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(salonServicesProvider(widget.salonId));

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 90)),
            focusedDay: _selectedDay,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            onDaySelected: (selected, focused) {
              setState(() => _selectedDay = selected);
            },
            calendarStyle: const CalendarStyle(
              selectedDecoration: BoxDecoration(
                  color: AppColors.accent, shape: BoxShape.circle),
              todayDecoration: BoxDecoration(
                  color: AppColors.surface, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Service', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          services.when(
            data: (list) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: list
                  .map((svc) => ChoiceChip(
                        label: Text('${svc.name} · \$${svc.price.toStringAsFixed(0)}'),
                        selected: _selectedServiceId == svc.id,
                        onSelected: (_) =>
                            setState(() => _selectedServiceId = svc.id),
                      ))
                  .toList(),
            ),
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 20),
          const Text('Time', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _timeSlots
                .map((slot) => ChoiceChip(
                      label: Text(slot),
                      selected: _selectedSlot == slot,
                      onSelected: (_) => setState(() => _selectedSlot = slot),
                    ))
                .toList(),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: (_selectedSlot != null &&
                    _selectedServiceId != null &&
                    !_submitting)
                ? _confirm
                : null,
            child: _submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Confirm Booking'),
          ),
        ],
      ),
    );
  }
}
