class Salon {
  final String id;
  final String ownerId;
  final String name;
  final String? description;
  final String city;
  final String? state; // nullable: not every country uses states/provinces
  final String country;
  final String? phone;
  final String? address;
  final String? coverImageUrl;
  final double rating;
  final String listingStatus;

  const Salon({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description,
    required this.city,
    required this.state,
    required this.country,
    this.phone,
    this.address,
    this.coverImageUrl,
    required this.rating,
    required this.listingStatus,
  });

  /// City + state for display, omitting state when the salon has none.
  String get locationLabel => state == null || state!.isEmpty ? city : '$city, $state';

  factory Salon.fromMap(Map<String, dynamic> map) => Salon(
        id: map['id'] as String,
        ownerId: map['owner_id'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        city: map['city'] as String,
        state: map['state'] as String?,
        country: map['country'] as String,
        phone: map['phone'] as String?,
        address: map['address'] as String?,
        coverImageUrl: map['cover_image_url'] as String?,
        rating: (map['rating'] as num?)?.toDouble() ?? 0,
        listingStatus: map['listing_status'] as String,
      );
}

class SalonService {
  final String id;
  final String salonId;
  final String name;
  final double price;
  final int durationMinutes;

  const SalonService({
    required this.id,
    required this.salonId,
    required this.name,
    required this.price,
    required this.durationMinutes,
  });

  factory SalonService.fromMap(Map<String, dynamic> map) => SalonService(
        id: map['id'] as String,
        salonId: map['salon_id'] as String,
        name: map['name'] as String,
        price: (map['price'] as num).toDouble(),
        durationMinutes: map['duration_minutes'] as int,
      );
}
