import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

enum EventCategory { wedding, corporate, concert, birthday, festival, other }

enum EventStatus { draft, active, completed, cancelled }

class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.organizerId,
    required this.organizerName,
    required this.category,
    required this.date,
    required this.endDate,
    required this.venue,
    required this.city,
    required this.address,
    required this.ticketPrice,
    required this.vipPrice,
    required this.totalCapacity,
    required this.vipCapacity,
    required this.ticketsSold,
    required this.vipSold,
    required this.imageUrl,
    required this.tags,
    required this.status,
    required this.vendorIds,
    required this.sponsorIds,
    required this.isRemoved,
    required this.createdAt,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String title;
  final String description;
  final String organizerId;
  final String organizerName;
  final EventCategory category;
  final DateTime date;
  final DateTime? endDate;
  final String venue;
  final String city;
  final String address;
  final double ticketPrice;
  final double vipPrice;
  final int totalCapacity;
  final int vipCapacity;
  final int ticketsSold;
  final int vipSold;
  final String imageUrl;
  final List<String> tags;
  final EventStatus status;
  final List<String> vendorIds;
  final List<String> sponsorIds;
  final bool isRemoved;
  final DateTime createdAt;
  final double latitude;
  final double longitude;

  int get availableTickets {
    final generalAvailable = totalCapacity - ticketsSold;
    final vipAvailable = vipCapacity - vipSold;
    return (generalAvailable + vipAvailable).clamp(
      0,
      totalCapacity + vipCapacity,
    );
  }

  double get occupancyRate {
    final capacity = totalCapacity + vipCapacity;
    if (capacity == 0) return 0;
    return ((ticketsSold + vipSold) / capacity).clamp(0, 1);
  }

  bool get isUpcoming => date.isAfter(DateTime.now());

  String get formattedDate => DateFormat('d MMM y').format(date);

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      organizerId: json['organizerId'] as String? ?? '',
      organizerName: json['organizerName'] as String? ?? '',
      category: _eventCategoryFromString(json['category'] as String?),
      date: _dateTimeFromJson(json['date']),
      endDate: _nullableDateTimeFromJson(json['endDate']),
      venue: json['venue'] as String? ?? '',
      city: json['city'] as String? ?? '',
      address: json['address'] as String? ?? '',
      ticketPrice: _doubleFromJson(json['ticketPrice']),
      vipPrice: _doubleFromJson(json['vipPrice']),
      totalCapacity: _intFromJson(json['totalCapacity']),
      vipCapacity: _intFromJson(json['vipCapacity']),
      ticketsSold: _intFromJson(json['ticketsSold']),
      vipSold: _intFromJson(json['vipSold']),
      imageUrl: json['imageUrl'] as String? ?? '',
      tags: _stringListFromJson(json['tags']),
      status: _eventStatusFromString(json['status'] as String?),
      vendorIds: List<String>.from(json['vendorIds'] ?? []),
      sponsorIds: List<String>.from(json['sponsorIds'] ?? []),
      isRemoved:
          json['isRemoved'] as bool? ??
          ((json['status'] as String?) == 'removed'),
      createdAt: _dateTimeFromJson(json['createdAt']),
      latitude: _doubleFromJson(json['latitude']),
      longitude: _doubleFromJson(json['longitude']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'category': category.name,
      'date': Timestamp.fromDate(date),
      'endDate': endDate == null ? null : Timestamp.fromDate(endDate!),
      'venue': venue,
      'city': city,
      'address': address,
      'ticketPrice': ticketPrice,
      'vipPrice': vipPrice,
      'totalCapacity': totalCapacity,
      'vipCapacity': vipCapacity,
      'ticketsSold': ticketsSold,
      'vipSold': vipSold,
      'imageUrl': imageUrl,
      'tags': tags,
      'status': status.name,
      'vendorIds': vendorIds,
      'sponsorIds': sponsorIds,
      'isRemoved': isRemoved,
      'createdAt': Timestamp.fromDate(createdAt),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  EventModel copyWith({
    String? id,
    String? title,
    String? description,
    String? organizerId,
    String? organizerName,
    EventCategory? category,
    DateTime? date,
    DateTime? endDate,
    String? venue,
    String? city,
    String? address,
    double? ticketPrice,
    double? vipPrice,
    int? totalCapacity,
    int? vipCapacity,
    int? ticketsSold,
    int? vipSold,
    String? imageUrl,
    List<String>? tags,
    EventStatus? status,
    List<String>? vendorIds,
    List<String>? sponsorIds,
    bool? isRemoved,
    DateTime? createdAt,
    double? latitude,
    double? longitude,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      category: category ?? this.category,
      date: date ?? this.date,
      endDate: endDate ?? this.endDate,
      venue: venue ?? this.venue,
      city: city ?? this.city,
      address: address ?? this.address,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      vipPrice: vipPrice ?? this.vipPrice,
      totalCapacity: totalCapacity ?? this.totalCapacity,
      vipCapacity: vipCapacity ?? this.vipCapacity,
      ticketsSold: ticketsSold ?? this.ticketsSold,
      vipSold: vipSold ?? this.vipSold,
      imageUrl: imageUrl ?? this.imageUrl,
      tags: tags ?? this.tags,
      status: status ?? this.status,
      vendorIds: vendorIds ?? this.vendorIds,
      sponsorIds: sponsorIds ?? this.sponsorIds,
      isRemoved: isRemoved ?? this.isRemoved,
      createdAt: createdAt ?? this.createdAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}

EventCategory _eventCategoryFromString(String? value) {
  return EventCategory.values.firstWhere(
    (category) => category.name == value,
    orElse: () => EventCategory.other,
  );
}

EventStatus _eventStatusFromString(String? value) {
  return EventStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => EventStatus.draft,
  );
}

DateTime _dateTimeFromJson(Object? value) {
  return _nullableDateTimeFromJson(value) ?? DateTime.now();
}

DateTime? _nullableDateTimeFromJson(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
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

List<String> _stringListFromJson(Object? value) {
  if (value is List) return value.map((item) => item.toString()).toList();
  return const [];
}
