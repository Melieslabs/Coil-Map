class Booking {
  final String id;
  final String salonId;
  final String consumerId;
  final String serviceId;
  final DateTime date;
  final String timeSlot;
  final String status;

  const Booking({
    required this.id,
    required this.salonId,
    required this.consumerId,
    required this.serviceId,
    required this.date,
    required this.timeSlot,
    required this.status,
  });

  factory Booking.fromMap(Map<String, dynamic> map) => Booking(
        id: map['id'] as String,
        salonId: map['salon_id'] as String,
        consumerId: map['consumer_id'] as String,
        serviceId: map['service_id'] as String,
        date: DateTime.parse(map['date'] as String),
        timeSlot: map['time_slot'] as String,
        status: map['status'] as String,
      );
}
