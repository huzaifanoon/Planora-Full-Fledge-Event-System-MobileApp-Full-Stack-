import 'package:cloud_firestore/cloud_firestore.dart';

enum SponsorRequestStatus { pending, accepted, declined }

class SponsorRequestModel {
  const SponsorRequestModel({
    required this.id,
    required this.organizerId,
    required this.organizerName,
    required this.eventId,
    required this.eventTitle,
    required this.sponsorCompanyId,
    required this.companyName,
    required this.companyEmail,
    required this.requestedAmount,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String organizerId;
  final String organizerName;
  final String eventId;
  final String eventTitle;
  final String sponsorCompanyId;
  final String companyName;
  final String companyEmail;
  final double requestedAmount;
  final String message;
  final SponsorRequestStatus status;
  final DateTime createdAt;

  factory SponsorRequestModel.fromJson(Map<String, dynamic> json) {
    return SponsorRequestModel(
      id: json['id'] as String? ?? '',
      organizerId: json['organizerId'] as String? ?? '',
      organizerName: json['organizerName'] as String? ?? '',
      eventId: json['eventId'] as String? ?? '',
      eventTitle: json['eventTitle'] as String? ?? '',
      sponsorCompanyId: json['sponsorCompanyId'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      companyEmail: json['companyEmail'] as String? ?? '',
      requestedAmount: _doubleFromJson(json['requestedAmount']),
      message: json['message'] as String? ?? '',
      status: _sponsorRequestStatusFromString(json['status'] as String?),
      createdAt: _dateTimeFromJson(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'eventId': eventId,
      'eventTitle': eventTitle,
      'sponsorCompanyId': sponsorCompanyId,
      'companyName': companyName,
      'companyEmail': companyEmail,
      'requestedAmount': requestedAmount,
      'message': message,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  SponsorRequestModel copyWith({
    String? id,
    String? organizerId,
    String? organizerName,
    String? eventId,
    String? eventTitle,
    String? sponsorCompanyId,
    String? companyName,
    String? companyEmail,
    double? requestedAmount,
    String? message,
    SponsorRequestStatus? status,
    DateTime? createdAt,
  }) {
    return SponsorRequestModel(
      id: id ?? this.id,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      sponsorCompanyId: sponsorCompanyId ?? this.sponsorCompanyId,
      companyName: companyName ?? this.companyName,
      companyEmail: companyEmail ?? this.companyEmail,
      requestedAmount: requestedAmount ?? this.requestedAmount,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

SponsorRequestStatus _sponsorRequestStatusFromString(String? value) {
  return SponsorRequestStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => SponsorRequestStatus.pending,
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
