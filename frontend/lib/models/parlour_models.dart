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
}

class BeautyParlour {
  final String id;
  final String name;
  final String tagline;
  final String address;
  final String phone;
  final double rating;
  final int reviewCount;
  final int activeBookingsToday;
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
    required this.phone,
    required this.rating,
    required this.reviewCount,
    required this.activeBookingsToday,
    required this.nextAvailableSlot,
    required this.category,
    required this.isOpen,
    required this.bannerColors,
    required this.services,
    required this.bookedSlots,
  });
}

class BookingRecord {
  final String id;
  final String parlourName;
  final String parlourPhone;
  final String servicesSummary;
  final String dateLabel;
  final String timeSlot;
  final int totalAmount;
  final String status; // Upcoming, Completed, Cancelled

  const BookingRecord({
    required this.id,
    required this.parlourName,
    required this.parlourPhone,
    required this.servicesSummary,
    required this.dateLabel,
    required this.timeSlot,
    required this.totalAmount,
    required this.status,
  });
}

class MockParlourData {
  static const List<String> categories = [
    'All',
    'Bridal',
    'Facial & Glow',
    'Hair & Spa',
    'Nails',
    'Makeup',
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

  static const List<BeautyParlour> parlours = [
    BeautyParlour(
      id: 'p1',
      name: 'Glow & Grace Beauty Lounge',
      tagline: 'Bridal Makeup • Hydra Facial • Hair Studio',
      address: 'FC Road, Near Goodluck Chowk, Pune',
      phone: '+919876543210',
      rating: 4.9,
      reviewCount: 340,
      activeBookingsToday: 14,
      nextAvailableSlot: '02:30 PM',
      category: 'Bridal',
      isOpen: true,
      bannerColors: [Color(0xFFE91E63), Color(0xFFF48FB1)],
      bookedSlots: ['10:00 AM', '11:30 AM', '01:00 PM'],
      services: [
        ParlourServiceItem(id: 's1', name: 'HD Bridal Makeup', price: 6999, duration: '2 hr 30 min'),
        ParlourServiceItem(id: 's2', name: 'Korean Glass Skin Facial', price: 1499, duration: '60 min'),
        ParlourServiceItem(id: 's3', name: 'Keratin Hair Spa', price: 1199, duration: '50 min'),
        ParlourServiceItem(id: 's4', name: 'Gel Nail Extensions', price: 899, duration: '45 min'),
      ],
    ),
    BeautyParlour(
      id: 'p2',
      name: 'Blush & Bloom Salon',
      tagline: 'Luxury Skin Care • Party Makeup • Manicure',
      address: 'Kothrud, Paud Road, Pune',
      phone: '+919822334455',
      rating: 4.8,
      reviewCount: 218,
      activeBookingsToday: 9,
      nextAvailableSlot: '01:00 PM',
      category: 'Facial & Glow',
      isOpen: true,
      bannerColors: [Color(0xFFAB47BC), Color(0xFFF06292)],
      bookedSlots: ['10:00 AM', '11:30 AM'],
      services: [
        ParlourServiceItem(id: 's5', name: '24K Gold Radiance Facial', price: 1299, duration: '55 min'),
        ParlourServiceItem(id: 's6', name: 'Party Glow Makeup', price: 2499, duration: '75 min'),
        ParlourServiceItem(id: 's7', name: 'Rose Petal Pedicure', price: 699, duration: '40 min'),
        ParlourServiceItem(id: 's8', name: 'Eyebrow & Upper Lip Threading', price: 149, duration: '15 min'),
      ],
    ),
    BeautyParlour(
      id: 'p3',
      name: 'Velvet Rose Beauty Studio',
      tagline: 'Hair Colour • Smoothening • Nail Art',
      address: 'Viman Nagar, Phoenix Market Road, Pune',
      phone: '+919765432109',
      rating: 4.7,
      reviewCount: 165,
      activeBookingsToday: 7,
      nextAvailableSlot: '11:30 AM',
      category: 'Hair & Spa',
      isOpen: true,
      bannerColors: [Color(0xFFEC407A), Color(0xFFFFAB91)],
      bookedSlots: ['10:00 AM', '04:00 PM'],
      services: [
        ParlourServiceItem(id: 's9', name: 'Balayage Hair Colour', price: 3499, duration: '2 hr'),
        ParlourServiceItem(id: 's10', name: 'Deep Nourish Hair Spa', price: 799, duration: '45 min'),
        ParlourServiceItem(id: 's11', name: 'French Nail Art', price: 749, duration: '40 min'),
      ],
    ),
    BeautyParlour(
      id: 'p4',
      name: 'Apsara Bridal & Nails',
      tagline: 'Saree Draping • Mehendi • Nail Studio',
      address: 'Baner High Street, Pune',
      phone: '+919911223344',
      rating: 4.9,
      reviewCount: 289,
      activeBookingsToday: 11,
      nextAvailableSlot: '04:00 PM',
      category: 'Nails',
      isOpen: true,
      bannerColors: [Color(0xFFC2185B), Color(0xFFCE93D8)],
      bookedSlots: ['10:00 AM', '11:30 AM', '01:00 PM', '02:30 PM'],
      services: [
        ParlourServiceItem(id: 's12', name: 'Acrylic Bridal Nails', price: 1599, duration: '70 min'),
        ParlourServiceItem(id: 's13', name: 'Saree Draping + Hairdo', price: 999, duration: '45 min'),
        ParlourServiceItem(id: 's14', name: 'De-Tan Cleanup', price: 599, duration: '35 min'),
      ],
    ),
  ];

  static final List<BookingRecord> initialBookings = [
    const BookingRecord(
      id: 'b1',
      parlourName: 'Glow & Grace Beauty Lounge',
      parlourPhone: '+919876543210',
      servicesSummary: 'Korean Glass Skin Facial, Keratin Hair Spa',
      dateLabel: 'Today',
      timeSlot: '04:00 PM',
      totalAmount: 2698,
      status: 'Upcoming',
    ),
    const BookingRecord(
      id: 'b2',
      parlourName: 'Blush & Bloom Salon',
      parlourPhone: '+919822334455',
      servicesSummary: 'Rose Petal Pedicure',
      dateLabel: '28 Nov',
      timeSlot: '11:30 AM',
      totalAmount: 699,
      status: 'Completed',
    ),
  ];
}
