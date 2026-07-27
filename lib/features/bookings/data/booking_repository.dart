import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/booking.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(ref.watch(supabaseProvider));
});

class BookingRepository {
  final SupabaseClient _client;
  BookingRepository(this._client);

  Future<void> createBooking({
    required String salonId,
    required String serviceId,
    required DateTime date,
    required String timeSlot,
  }) async {
    final consumerId = _client.auth.currentUser?.id;
    if (consumerId == null) throw StateError('Not signed in.');
    await _client.from('bookings').insert({
      'salon_id': salonId,
      'consumer_id': consumerId,
      'service_id': serviceId,
      'date': date.toIso8601String().split('T').first,
      'time_slot': timeSlot,
      'status': 'pending',
    });
  }

  Future<List<Booking>> myBookings() async {
    final consumerId = _client.auth.currentUser?.id;
    if (consumerId == null) return [];
    final rows = await _client
        .from('bookings')
        .select()
        .eq('consumer_id', consumerId)
        .order('date', ascending: false);
    return (rows as List).map((r) => Booking.fromMap(r)).toList();
  }

  Future<List<Booking>> bookingsForSalon(String salonId) async {
    final rows = await _client
        .from('bookings')
        .select()
        .eq('salon_id', salonId)
        .order('date');
    return (rows as List).map((r) => Booking.fromMap(r)).toList();
  }

  Future<void> updateStatus(String bookingId, String status) async {
    await _client.from('bookings').update({'status': status}).eq('id', bookingId);
  }
}

final myBookingsProvider = FutureProvider.autoDispose<List<Booking>>((ref) {
  ref.watch(authStateProvider); // rebuild on sign-in/out
  return ref.watch(bookingRepositoryProvider).myBookings();
});

final salonBookingsProvider =
    FutureProvider.autoDispose.family<List<Booking>, String>((ref, salonId) {
  return ref.watch(bookingRepositoryProvider).bookingsForSalon(salonId);
});
