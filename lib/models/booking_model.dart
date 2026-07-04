import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus { pending, confirmed, declined, completed }

class BookingModel {
  const BookingModel({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    required this.clientId,
    required this.clientName,
    required this.eventId,
    required this.eventName,
    required this.date,
    required this.amount,
    required this.status,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String vendorId;
  final String vendorName;
  final String clientId;
  final String clientName;
  final String eventId;
  final String eventName;
  final DateTime date;
  final double amount;
  final BookingStatus status;
  final String message;
  final DateTime createdAt;

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as String? ?? '',
      vendorId: json['vendorId'] as String? ?? '',
      vendorName: json['vendorName'] as String? ?? '',
      clientId: json['clientId'] as String? ?? '',
      clientName: json['clientName'] as String? ?? '',
      eventId: json['eventId'] as String? ?? '',
      eventName: json['eventName'] as String? ?? '',
      date: _dateTimeFromJson(json['date']),
      amount: _doubleFromJson(json['amount']),
      status: _bookingStatusFromString(json['status'] as String?),
      message: json['message'] as String? ?? '',
      createdAt: _dateTimeFromJson(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendorId': vendorId,
      'vendorName': vendorName,
      'clientId': clientId,
      'clientName': clientName,
      'eventId': eventId,
      'eventName': eventName,
      'date': Timestamp.fromDate(date),
      'amount': amount,
      'status': status.name,
      'message': message,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  BookingModel copyWith({
    String? id,
    String? vendorId,
    String? vendorName,
    String? clientId,
    String? clientName,
    String? eventId,
    String? eventName,
    DateTime? date,
    double? amount,
    BookingStatus? status,
    String? message,
    DateTime? createdAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      vendorId: vendorId ?? this.vendorId,
      vendorName: vendorName ?? this.vendorName,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      eventId: eventId ?? this.eventId,
      eventName: eventName ?? this.eventName,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

BookingStatus _bookingStatusFromString(String? value) {
  return BookingStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => BookingStatus.pending,
  );
}

DateTime _dateTimeFromJson(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}

double _doubleFromJson(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}
