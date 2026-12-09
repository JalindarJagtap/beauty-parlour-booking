import 'package:flutter/material.dart';

class ParlourServiceItem {
  final String id;
  final String name;
  final int price;
  final String duration;

  const ParlourServiceItem({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
  });

  factory ParlourServiceItem.fromJson(Map<String, dynamic> json) {
    return ParlourServiceItem(
      id: '${json['id'] ?? ''}',
      name: (json['name'] ?? '').toString(),
      price: int.tryParse('${json['price'] ?? 0}') ?? 0,
      duration: (json['duration'] ?? '45 min').toString(),
    );
  }
}

class BeautyParlour {
  final int id;
  final String name;
  final String tagline;
  final String address;
  final String city;
  final String phone;
  final double rating;
  final int reviewCount;
  final int activeBookingsToday;
  final double? distanceKm;
  final String nextAvailableSlot;
  final String category;
  final bool isOpen;
  final List<Color> bannerColors;
  final List<ParlourServiceItem> services;
  final List<String> bookedSlots;

  const BeautyParlour({
    required this.id,
    required this.name,
    required this.tagline,
    required this.address,
    required this.city,
    required this.phone,
    required this.rating,
    required this.reviewCount,
    required this.activeBookingsToday,
    required this.distanceKm,
    required this.nextAvailableSlot,
    required this.category,
    required this.isOpen,
    required this.bannerColors,
    required this.services,
    required this.bookedSlots,
  });

  static Color _parseHex(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  factory BeautyParlour.fromJson(Map<String, dynamic> json) {
    final booked = (json['booked_slots'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final nextSlot = MockParlourData.allTimeSlots.firstWhere(
      (s) => !booked.contains(s),
      orElse: () => '07:00 PM',
    );
    final rawServices = (json['services'] as List<dynamic>? ?? []);
    return BeautyParlour(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      name: (json['name'] ?? '').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? 'Pune').toString(),
      phone: (json['phone'] ?? '').toString(),
      rating: double.tryParse('${json['rating'] ?? 4.8}') ?? 4.8,
      reviewCount: int.tryParse('${json['review_count'] ?? 100}') ?? 100,
      activeBookingsToday: int.tryParse('${json['active_bookings_today'] ?? 0}') ?? 0,
      distanceKm: json['distance_km'] != null
          ? double.tryParse('${json['distance_km']}')
          : null,
      nextAvailableSlot: nextSlot,
      category: (json['category'] ?? 'Bridal').toString(),
      isOpen: json['is_open'] != false,
      bannerColors: [
        _parseHex(json['banner_color_1']?.toString(), const Color(0xFFE91E63)),
        _parseHex(json['banner_color_2']?.toString(), const Color(0xFFF48FB1)),
      ],
      services: rawServices
          .map((s) => ParlourServiceItem.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList(),
      bookedSlots: booked,
    );
  }
}

class BookingRecord {
  final int id;
  final int parlourId;
  final String parlourName;
  final String parlourPhone;
  final String servicesSummary;
  final String dateLabel;
  final String timeSlot;
  final int totalAmount;
  final String status;

  const BookingRecord({
    required this.id,
    required this.parlourId,
    required this.parlourName,
    required this.parlourPhone,
    required this.servicesSummary,
    required this.dateLabel,
    required this.timeSlot,
    required this.totalAmount,
    required this.status,
  });

  factory BookingRecord.fromJson(Map<String, dynamic> json) {
    return BookingRecord(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      parlourId: int.tryParse('${json['parlour_id'] ?? 0}') ?? 0,
      parlourName: (json['parlour_name'] ?? '').toString(),
      parlourPhone: (json['parlour_phone'] ?? '').toString(),
      servicesSummary: (json['services_summary'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? '').toString(),
      timeSlot: (json['time_slot'] ?? '').toString(),
      totalAmount: int.tryParse('${json['total_amount'] ?? 0}') ?? 0,
      status: (json['status'] ?? 'Upcoming').toString(),
    );
  }
}

class MockParlourData {
  static const List<String> categories = [
    'All',
    'Bridal',
    'Facial & Glow',
    'Hair & Spa',
    'Nails',
    'Makeup',
    'Mehendi',
    'Skin Care',
    'Waxing & Threading',
  ];

  static const List<String> allTimeSlots = [
    '10:00 AM',
    '11:30 AM',
    '01:00 PM',
    '02:30 PM',
    '04:00 PM',
    '05:30 PM',
    '07:00 PM',
  ];
}
