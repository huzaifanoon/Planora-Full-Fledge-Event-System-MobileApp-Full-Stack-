import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketType { general, vip }

enum TicketStatus { active, used, cancelled }

class TicketModel {
  const TicketModel({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.eventDate,
    required this.userId,
    required this.userName,
    required this.type,
    required this.quantity,
    required this.totalAmount,
    required this.purchaseDate,
    required this.qrData,
    required this.status,
    required this.transactionId,
  });

  final String id;
  final String eventId;
  final String eventTitle;
  final DateTime eventDate;
  final String userId;
  final String userName;
  final TicketType type;
  final int quantity;
  final double totalAmount;
  final DateTime purchaseDate;
  final String qrData;
  final TicketStatus status;
  final String transactionId;

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      id: json['id'] as String? ?? '',
      eventId: json['eventId'] as String? ?? '',
      eventTitle: json['eventTitle'] as String? ?? '',
      eventDate: _dateTimeFromJson(json['eventDate']),
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? '',
      type: _ticketTypeFromString(json['type'] as String?),
      quantity: _intFromJson(json['quantity']),
      totalAmount: _doubleFromJson(json['totalAmount']),
      purchaseDate: _dateTimeFromJson(json['purchaseDate']),
      qrData: json['qrData'] as String? ?? '',
      status: _ticketStatusFromString(json['status'] as String?),
      transactionId: json['transactionId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventId': eventId,
      'eventTitle': eventTitle,
      'eventDate': Timestamp.fromDate(eventDate),
      'userId': userId,
      'userName': userName,
      'type': type.name,
      'quantity': quantity,
      'totalAmount': totalAmount,
      'purchaseDate': Timestamp.fromDate(purchaseDate),
      'qrData': qrData,
      'status': status.name,
      'transactionId': transactionId,
    };
  }

  TicketModel copyWith({
    String? id,
    String? eventId,
    String? eventTitle,
    DateTime? eventDate,
    String? userId,
    String? userName,
    TicketType? type,
    int? quantity,
    double? totalAmount,
    DateTime? purchaseDate,
    String? qrData,
    TicketStatus? status,
    String? transactionId,
  }) {
    return TicketModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      eventDate: eventDate ?? this.eventDate,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      type: type ?? this.type,
      quantity: quantity ?? this.quantity,
      totalAmount: totalAmount ?? this.totalAmount,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      qrData: qrData ?? this.qrData,
      status: status ?? this.status,
      transactionId: transactionId ?? this.transactionId,
    );
  }
}

TicketType _ticketTypeFromString(String? value) {
  return TicketType.values.firstWhere(
    (type) => type.name == value,
    orElse: () => TicketType.general,
  );
}

TicketStatus _ticketStatusFromString(String? value) {
  return TicketStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => TicketStatus.active,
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

int _intFromJson(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
