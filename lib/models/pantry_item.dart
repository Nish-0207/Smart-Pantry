import 'package:cloud_firestore/cloud_firestore.dart';

class PantryItem {
  final String id;
  final String name;
  final DateTime expiryDate;
  final double price;
  final String currency; // New Field
  final String? note;

  PantryItem({
    required this.id,
    required this.name,
    required this.expiryDate,
    required this.price,
    this.currency = '₹', // Default to Rupee
    this.note,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'expiryDate': Timestamp.fromDate(expiryDate),
      'price': price,
      'currency': currency,
      'note': note,
    };
  }

  factory PantryItem.fromMap(Map<String, dynamic> map) {
    return PantryItem(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Unknown',
      expiryDate: (map['expiryDate'] as Timestamp).toDate(),
      price: (map['price'] as num).toDouble(),
      currency: map['currency'] ?? '₹',
      note: map['note'],
    );
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }
}