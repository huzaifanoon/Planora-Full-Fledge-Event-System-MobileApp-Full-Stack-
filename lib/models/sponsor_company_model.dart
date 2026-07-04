import 'package:cloud_firestore/cloud_firestore.dart';

class SponsorCompanyModel {
  const SponsorCompanyModel({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.website,
    required this.tier,
    required this.isActive,
    required this.addedAt,
    this.industry = '',
    this.contactEmail = '',
    this.description = '',
    this.addedBy = '',
  });

  final String id;
  final String name;
  final String logoUrl;
  final String website;
  final String tier; // 'Gold' | 'Silver' | 'Bronze'
  final bool isActive;
  final DateTime addedAt;
  final String industry;
  final String contactEmail;
  final String description;
  final String addedBy;

  factory SponsorCompanyModel.fromJson(Map<String, dynamic> json) {
    return SponsorCompanyModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      logoUrl: json['logoUrl'] as String? ?? '',
      // Support both field-name variants for backwards compat
      website: (json['website'] as String?) ?? (json['websiteUrl'] as String?) ?? '',
      tier: (json['tier'] as String?) ?? (json['industry'] as String?) ?? 'Gold',
      isActive: json['isActive'] as bool? ?? true,
      addedAt: _dateTimeFromJson(json['addedAt']),
      industry: json['industry'] as String? ?? '',
      contactEmail: json['contactEmail'] as String? ?? '',
      description: json['description'] as String? ?? '',
      addedBy: json['addedBy'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logoUrl': logoUrl,
      'website': website,
      'tier': tier,
      'isActive': isActive,
      'addedAt': Timestamp.fromDate(addedAt),
      'industry': industry,
      'contactEmail': contactEmail,
      'description': description,
      'addedBy': addedBy,
    };
  }

  SponsorCompanyModel copyWith({
    String? id,
    String? name,
    String? logoUrl,
    String? website,
    String? tier,
    bool? isActive,
    DateTime? addedAt,
    String? industry,
    String? contactEmail,
    String? description,
    String? addedBy,
  }) {
    return SponsorCompanyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      logoUrl: logoUrl ?? this.logoUrl,
      website: website ?? this.website,
      tier: tier ?? this.tier,
      isActive: isActive ?? this.isActive,
      addedAt: addedAt ?? this.addedAt,
      industry: industry ?? this.industry,
      contactEmail: contactEmail ?? this.contactEmail,
      description: description ?? this.description,
      addedBy: addedBy ?? this.addedBy,
    );
  }
}

DateTime _dateTimeFromJson(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}
