import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

Future<void> seedDatabase() async {
  final firestore = FirebaseFirestore.instance;
  final random = Random();

  print('Starting database seeding...');

  try {
    // 1. Create Organizer
    final organizerId = 'demo_organizer_${random.nextInt(1000)}';
    await firestore.collection('users').doc(organizerId).set({
      'id': organizerId,
      'name': 'Demo Organizer',
      'email': 'organizer@demo.com',
      'role': 'organizer',
      'city': 'Lahore',
      'phone': '03001234567',
      'joinDate': FieldValue.serverTimestamp(),
      'bio': 'We organize the best tech events in town.',
      'preferences': {},
    });

    // 2. Create Events
    final categories = ['Conference', 'Workshop', 'Meetup', 'Exhibition'];
    final cities = ['Lahore', 'Karachi', 'Islamabad'];
    
    final batch = firestore.batch();

    for (int i = 1; i <= 5; i++) {
      final eventRef = firestore.collection('events').doc();
      final date = DateTime.now().add(Duration(days: random.nextInt(60) + 10));
      
      batch.set(eventRef, {
        'id': eventRef.id,
        'organizerId': organizerId,
        'title': 'Demo Event $i: ${categories[random.nextInt(categories.length)]}',
        'description': 'This is a sample event created for demonstration purposes. It features great speakers and networking opportunities.',
        'date': Timestamp.fromDate(date),
        'location': 'Convention Center, ${cities[random.nextInt(cities.length)]}',
        'city': cities[random.nextInt(cities.length)],
        'category': categories[random.nextInt(categories.length)],
        'capacity': 100 + random.nextInt(400),
        'ticketsSold': random.nextInt(50),
        'ticketPrice': (random.nextInt(50) + 10) * 100.0,
        'bannerUrl': 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=800&q=80',
        'status': 'published',
        'createdAt': FieldValue.serverTimestamp(),
        'tags': ['Tech', 'Networking', 'Demo'],
        'connectedVendorIds': [],
        'sponsors': [],
      });
    }

    // 3. Create Vendors
    final vendorCategories = ['venue', 'catering', 'photography', 'decor', 'entertainment'];
    
    for (int i = 1; i <= 8; i++) {
      final vendorRef = firestore.collection('vendors').doc();
      batch.set(vendorRef, {
        'id': vendorRef.id,
        'ownerId': 'demo_vendor_owner_${random.nextInt(1000)}',
        'name': 'Premium ${vendorCategories[random.nextInt(vendorCategories.length)].toUpperCase()} Services $i',
        'category': vendorCategories[random.nextInt(vendorCategories.length)],
        'description': 'Top-notch vendor services for your events. We guarantee satisfaction and premium quality delivery.',
        'priceRange': {
          'min': 5000.0 + random.nextInt(10000),
          'max': 20000.0 + random.nextInt(50000),
        },
        'city': cities[random.nextInt(cities.length)],
        'rating': 4.0 + (random.nextDouble()),
        'reviewCount': random.nextInt(100) + 5,
        'portfolioImages': [
          'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?w=800&q=80',
          'https://images.unsplash.com/photo-1464366400600-7168b8af9bc3?w=800&q=80',
        ],
        'isAvailable': true,
        'services': ['Premium Package', 'Standard Setup', 'Consultation'],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    print('Seeding completed successfully!');
  } catch (e) {
    print('Error during seeding: $e');
  }
}
