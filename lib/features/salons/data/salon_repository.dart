import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/salon.dart';

final salonRepositoryProvider = Provider<SalonRepository>((ref) {
  return SalonRepository(ref.watch(supabaseProvider));
});

class SalonSearchParams {
  final String? query;
  final String? category; // matched against service names, see note below
  final String? city;
  final String? state;
  final String? country;

  const SalonSearchParams(
      {this.query, this.category, this.city, this.state, this.country});

  @override
  bool operator ==(Object other) =>
      other is SalonSearchParams &&
      query == other.query &&
      category == other.category &&
      city == other.city &&
      state == other.state &&
      country == other.country;

  @override
  int get hashCode => Object.hash(query, category, city, state, country);
}

class SalonRepository {
  final SupabaseClient _client;
  SalonRepository(this._client);

  /// RLS already restricts non-owners to listing_status = 'published',
  /// so no extra client-side filtering is needed for the payment gate.
  Future<List<Salon>> search(SalonSearchParams params) async {
    var query = _client.from('salons').select();

    if (params.query != null && params.query!.isNotEmpty) {
      query = query.ilike('name', '%${params.query}%');
    }
    if (params.city != null) query = query.eq('city', params.city!);
    if (params.state != null) query = query.eq('state', params.state!);
    if (params.country != null) query = query.eq('country', params.country!);

    // Category is a service attribute, not a salon column — filter by
    // matching salon ids that offer a service in that category name.
    // Simplification for v1: exact category chip label == service name substring.
    if (params.category != null) {
      final serviceRows = await _client
          .from('services')
          .select('salon_id')
          .ilike('name', '%${params.category}%');
      final salonIds =
          (serviceRows as List).map((r) => r['salon_id'] as String).toSet();
      if (salonIds.isEmpty) return [];
      query = query.inFilter('id', salonIds.toList());
    }

    final rows = await query.order('rating', ascending: false);
    return (rows as List).map((r) => Salon.fromMap(r)).toList();
  }

  Future<Salon> getById(String salonId) async {
    final row =
        await _client.from('salons').select().eq('id', salonId).single();
    return Salon.fromMap(row);
  }

  Future<List<SalonService>> getServices(String salonId) async {
    final rows =
        await _client.from('services').select().eq('salon_id', salonId);
    return (rows as List).map((r) => SalonService.fromMap(r)).toList();
  }

  Future<List<String>> getGalleryPhotos(String salonId) async {
    final rows = await _client
        .from('salon_photos')
        .select('image_url')
        .eq('salon_id', salonId)
        .order('sort_order');
    return (rows as List).map((r) => r['image_url'] as String).toList();
  }
}

// --- Providers ---

final salonSearchProvider = FutureProvider.autoDispose
    .family<List<Salon>, SalonSearchParams>((ref, params) {
  return ref.watch(salonRepositoryProvider).search(params);
});

final salonDetailProvider =
    FutureProvider.autoDispose.family<Salon, String>((ref, salonId) {
  return ref.watch(salonRepositoryProvider).getById(salonId);
});

final salonServicesProvider = FutureProvider.autoDispose
    .family<List<SalonService>, String>((ref, salonId) {
  return ref.watch(salonRepositoryProvider).getServices(salonId);
});

final salonGalleryProvider =
    FutureProvider.autoDispose.family<List<String>, String>((ref, salonId) {
  return ref.watch(salonRepositoryProvider).getGalleryPhotos(salonId);
});
