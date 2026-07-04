import 'package:cloud_firestore/cloud_firestore.dart';

enum VendorCategory {
  venue,
  catering,
  photography,
  decoration,
  transport,
  music,
  mehendi,
  makeup,
  other,
}

class PriceRange {
  const PriceRange({required this.min, required this.max});

  final double min;
  final double max;

  factory PriceRange.fromJson(Map<String, dynamic>? json) {
    return PriceRange(
      min: _doubleFromJson(json?['min']),
      max: _doubleFromJson(json?['max']),
    );
  }

  Map<String, dynamic> toJson() {
    return {'min': min, 'max': max};
  }
}

class VendorModel {
  const VendorModel({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.category,
    required this.description,
    required this.priceRange,
    required this.city,
    required this.phone,
    required this.email,
    required this.portfolioImages,
    required this.rating,
    required this.reviewCount,
    required this.isAvailable,
    required this.services,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final VendorCategory category;
  final String description;
  final PriceRange priceRange;
  final String city;
  final String phone;
  final String email;
  final List<String> portfolioImages;
  final double rating;
  final int reviewCount;
  final bool isAvailable;
  final List<String> services;
  final DateTime createdAt;

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    return VendorModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      category: _vendorCategoryFromString(json['category'] as String?),
      description: json['description'] as String? ?? '',
      priceRange: PriceRange.fromJson(
        json['priceRange'] as Map<String, dynamic>?,
      ),
      city: json['city'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      portfolioImages: _stringListFromJson(json['portfolioImages']),
      rating: _doubleFromJson(json['rating']),
      reviewCount: _intFromJson(json['reviewCount']),
      isAvailable: json['isAvailable'] as bool? ?? true,
      services: _stringListFromJson(json['services']),
      createdAt: _dateTimeFromJson(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ownerId': ownerId,
      'category': category.name,
      'description': description,
      'priceRange': priceRange.toJson(),
      'city': city,
      'phone': phone,
      'email': email,
      'portfolioImages': portfolioImages,
      'rating': rating,
      'reviewCount': reviewCount,
      'isAvailable': isAvailable,
      'services': services,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  VendorModel copyWith({
    String? id,
    String? name,
    String? ownerId,
    VendorCategory? category,
    String? description,
    PriceRange? priceRange,
    String? city,
    String? phone,
    String? email,
    List<String>? portfolioImages,
    double? rating,
    int? reviewCount,
    bool? isAvailable,
    List<String>? services,
    DateTime? createdAt,
  }) {
    return VendorModel(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      category: category ?? this.category,
      description: description ?? this.description,
      priceRange: priceRange ?? this.priceRange,
      city: city ?? this.city,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      portfolioImages: portfolioImages ?? this.portfolioImages,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isAvailable: isAvailable ?? this.isAvailable,
      services: services ?? this.services,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

VendorCategory _vendorCategoryFromString(String? value) {
  return VendorCategory.values.firstWhere(
    (category) => category.name == value,
    orElse: () => VendorCategory.other,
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

List<String> _stringListFromJson(Object? value) {
  if (value is List) return value.map((item) => item.toString()).toList();
  return const [];
}
