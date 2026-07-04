import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking_model.dart';
import '../models/event_model.dart';
import '../models/sponsor_request_model.dart';
import '../models/ticket_model.dart';
import '../models/user_model.dart';
import '../models/vendor_model.dart';
import '../models/notification_model.dart';
import '../models/sponsor_company_model.dart';

class FirestoreServiceException implements Exception {
  const FirestoreServiceException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() {
    if (cause == null) return 'FirestoreServiceException: $message';
    return 'FirestoreServiceException: $message ($cause)';
  }
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');
  CollectionReference<Map<String, dynamic>> get _vendors =>
      _firestore.collection('vendors');
  CollectionReference<Map<String, dynamic>> get _tickets =>
      _firestore.collection('tickets');
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');
  CollectionReference<Map<String, dynamic>> get _sponsorRequests =>
      _firestore.collection('sponsorRequests');
  CollectionReference<Map<String, dynamic>> get _organizerInquiries =>
      _firestore.collection('organizerInquiries');
  CollectionReference<Map<String, dynamic>> get _adminActivityLog =>
      _firestore.collection('admin_activity_log');
  CollectionReference<Map<String, dynamic>> get _sponsorCompanies =>
      _firestore.collection('sponsor_companies');


  Future<void> createUser(UserModel user) async {
    try {
      await _users.doc(user.id).set(user.toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to create user', error, stackTrace);
    }
  }

  Stream<UserModel?> getUser(String uid) {
    try {
      return _users
          .doc(uid)
          .snapshots()
          .map((snapshot) {
            final data = snapshot.data();
            if (!snapshot.exists || data == null) return null;
            return UserModel.fromJson({...data, 'id': snapshot.id});
          })
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError('Failed to stream user', error, stackTrace);
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get user stream', error, stackTrace);
    }
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _users.doc(uid).update(data);
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update user', error, stackTrace);
    }
  }

  Stream<List<UserModel>> getOrganizers() {
    try {
      return _users
          .where('role', isEqualTo: UserRole.organizer.name)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => UserModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream organizers',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get organizer stream', error, stackTrace);
    }
  }

  Future<void> createOrganizerInquiry(Map<String, dynamic> inquiry) async {
    try {
      await _organizerInquiries.add({
        ...inquiry,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to create organizer inquiry',
        error,
        stackTrace,
      );
    }
  }

  Future<void> createEvent(EventModel event) async {
    try {
      final doc = event.id.isEmpty ? _events.doc() : _events.doc(event.id);
      await doc.set(event.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to create event', error, stackTrace);
    }
  }

  Stream<List<EventModel>> getEvents({String? city, String? category}) {
    try {
      Query<Map<String, dynamic>> query = _events;

      if (city != null && city.trim().isNotEmpty) {
        query = query.where('city', isEqualTo: city.trim());
      }
      if (category != null && category.trim().isNotEmpty) {
        query = query.where('category', isEqualTo: category.trim());
      }

      return query
          .orderBy('date')
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => EventModel.fromJson({...doc.data(), 'id': doc.id}),
                )
                .toList(),
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError('Failed to stream events', error, stackTrace);
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get event stream', error, stackTrace);
    }
  }

  Stream<List<EventModel>> getOrganizerEvents(String organizerId) {
    try {
      return _events
          .where('organizerId', isEqualTo: organizerId)
          .snapshots()
          .map(
            (snapshot) {
              final events = snapshot.docs
                  .map(
                    (doc) => EventModel.fromJson({...doc.data(), 'id': doc.id}),
                  )
                  .toList();
              events.sort((a, b) => b.date.compareTo(a.date));
              return events;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream organizer events',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get organizer event stream',
        error,
        stackTrace,
      );
    }
  }

  Future<EventModel?> getEventById(String eventId) async {
    try {
      final doc = await _events.doc(eventId).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return EventModel.fromJson({...data, 'id': doc.id});
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get event', error, stackTrace);
    }
  }

  Stream<EventModel?> getEventStream(String eventId) {
    try {
      return _events.doc(eventId).snapshots().map((doc) {
        final data = doc.data();
        if (!doc.exists || data == null) return null;
        try {
          return EventModel.fromJson({...data, 'id': doc.id});
        } catch (_) {
          return null;
        }
      }).handleError((Object error, StackTrace stack) {
        _throwServiceError('Failed to stream event snapshot', error, stack);
      });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to setup event stream', error, stackTrace);
    }
  }

  Future<void> updateEvent(String eventId, Map<String, dynamic> data) async {
    try {
      await _events.doc(eventId).update(data);
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update event', error, stackTrace);
    }
  }

  Future<void> deleteEvent(String eventId) async {
    try {
      await _events.doc(eventId).delete();
    } catch (error, stackTrace) {
      _throwServiceError('Failed to delete event', error, stackTrace);
    }
  }

  Stream<List<VendorModel>> getVendors({String? category, String? city}) {
    try {
      Query<Map<String, dynamic>> query = _vendors;

      if (category != null && category.trim().isNotEmpty) {
        query = query.where('category', isEqualTo: category.trim());
      }
      if (city != null && city.trim().isNotEmpty) {
        query = query.where('city', isEqualTo: city.trim());
      }

      return query.snapshots().map((snapshot) {
            final vendors = snapshot.docs
                .map((doc) {
                  try {
                    return VendorModel.fromJson({...doc.data(), 'id': doc.id});
                  } catch (_) {
                    return null;
                  }
                })
                .whereType<VendorModel>()
                .toList();
            vendors.sort((a, b) => b.rating.compareTo(a.rating));
            return vendors;
          })
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError('Failed to stream vendors', error, stackTrace);
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get vendor stream', error, stackTrace);
    }
  }

  Stream<List<VendorModel>> getOwnerListings(String ownerId) {
    try {
      return _vendors
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => VendorModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError('Failed to stream owner listings', error, stackTrace);
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get owner listings stream', error, stackTrace);
    }
  }

  Future<void> createVendor(VendorModel vendor) async {
    try {
      final doc = vendor.id.isEmpty ? _vendors.doc() : _vendors.doc(vendor.id);
      await doc.set(vendor.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to create vendor', error, stackTrace);
    }
  }

  Future<void> updateVendor(String vendorId, Map<String, dynamic> data) async {
    try {
      await _vendors.doc(vendorId).update(data);
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update vendor', error, stackTrace);
    }
  }

  Future<VendorModel?> getVendorById(String vendorId) async {
    try {
      final doc = await _vendors.doc(vendorId).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return VendorModel.fromJson({...data, 'id': doc.id});
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get vendor', error, stackTrace);
    }
  }

  Future<void> purchaseTicket(TicketModel ticket) async {
    try {
      EventModel? purchasedEvent;
      await _firestore.runTransaction((transaction) async {
        final eventRef = _events.doc(ticket.eventId);
        final eventSnapshot = await transaction.get(eventRef);
        final eventData = eventSnapshot.data();

        if (!eventSnapshot.exists || eventData == null) {
          throw const FirestoreServiceException('Event does not exist');
        }

        final event = EventModel.fromJson({
          ...eventData,
          'id': eventSnapshot.id,
        });
        purchasedEvent = event;
        final isVip = ticket.type == TicketType.vip;
        final sold = isVip ? event.vipSold : event.ticketsSold;
        final capacity = isVip ? event.vipCapacity : event.totalCapacity;

        if (sold + ticket.quantity > capacity) {
          throw const FirestoreServiceException('Not enough tickets available');
        }

        final ticketRef = ticket.id.isEmpty
            ? _tickets.doc()
            : _tickets.doc(ticket.id);
        final ticketToSave = ticket.copyWith(id: ticketRef.id);

        transaction.set(ticketRef, ticketToSave.toJson());
        transaction.update(eventRef, {
          isVip ? 'vipSold' : 'ticketsSold': FieldValue.increment(
            ticket.quantity,
          ),
        });
      });

      await sendNotificationToUser(
        NotificationModel(
          id: '',
          userId: ticket.userId,
          title: 'Ticket Confirmed',
          body:
              'Your ticket for ${ticket.eventTitle} is ready. Check My Tickets for your QR code.',
          type: 'ticket_confirmed',
          isRead: false,
          createdAt: DateTime.now(),
          metadata: {'eventId': ticket.eventId, 'ticketId': ticket.id},
        ),
      );

      if (purchasedEvent != null && purchasedEvent!.organizerId.isNotEmpty) {
        await sendNotificationToUser(
          NotificationModel(
            id: '',
            userId: purchasedEvent!.organizerId,
            title: 'New Ticket Sale',
            body:
                '${ticket.userName} purchased ${ticket.quantity} ${ticket.type.name.toUpperCase()} ticket(s) for ${ticket.eventTitle}.',
            type: 'ticket_purchased',
            isRead: false,
            createdAt: DateTime.now(),
            metadata: {'eventId': ticket.eventId, 'ticketId': ticket.id},
          ),
        );
      }
    } catch (error, stackTrace) {
      _throwServiceError('Failed to purchase ticket', error, stackTrace);
    }
  }

  Stream<List<TicketModel>> getUserTickets(String userId) {
    try {
      return _tickets
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map(
            (snapshot) {
              final tickets = snapshot.docs
                  .map(
                    (doc) => TicketModel.fromJson({...doc.data(), 'id': doc.id}),
                  )
                  .toList();
              tickets.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
              return tickets;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream user tickets',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get user ticket stream', error, stackTrace);
    }
  }

  Stream<List<TicketModel>> getEventTickets(String eventId) {
    try {
      return _tickets
          .where('eventId', isEqualTo: eventId)
          .snapshots()
          .map(
            (snapshot) {
              final tickets = snapshot.docs
                  .map(
                    (doc) => TicketModel.fromJson({...doc.data(), 'id': doc.id}),
                  )
                  .toList();
              tickets.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
              return tickets;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream event tickets',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get event ticket stream',
        error,
        stackTrace,
      );
    }
  }

  Future<void> createBooking(BookingModel booking) async {
    try {
      final doc = booking.id.isEmpty
          ? _bookings.doc()
          : _bookings.doc(booking.id);
      await doc.set(booking.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to create booking', error, stackTrace);
    }
  }

  Stream<List<BookingModel>> getVendorBookings(String vendorId) {
    try {
      return _bookings
          .where('vendorId', isEqualTo: vendorId)
          .snapshots()
          .map(
            (snapshot) {
              final bookings = snapshot.docs
                  .map((doc) {
                    try {
                      return BookingModel.fromJson({...doc.data(), 'id': doc.id});
                    } catch (_) {
                      return null;
                    }
                  })
                  .whereType<BookingModel>()
                  .toList();
              bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return bookings;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream vendor bookings',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get vendor booking stream',
        error,
        stackTrace,
      );
    }
  }

  Stream<List<BookingModel>> getClientBookings(String clientId) {
    try {
      return _bookings
          .where('clientId', isEqualTo: clientId)
          .snapshots()
          .map(
            (snapshot) {
              final bookings = snapshot.docs
                  .map(
                    (doc) => BookingModel.fromJson({...doc.data(), 'id': doc.id}),
                  )
                  .toList();
              bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return bookings;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream client bookings',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get client booking stream',
        error,
        stackTrace,
      );
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      final doc = await _bookings.doc(bookingId).get();
      if (!doc.exists || doc.data() == null) {
        throw const FirestoreServiceException('Booking not found');
      }

      final booking = BookingModel.fromJson({...doc.data()!, 'id': doc.id});
      await _bookings.doc(bookingId).update({'status': status});

      if (status != BookingStatus.confirmed.name) return;

      // Notify the client that their booking was confirmed.
      if (booking.clientId.isNotEmpty) {
        await sendNotificationToUser(
          NotificationModel(
            id: '',
            userId: booking.clientId,
            title: 'Booking Confirmed',
            body:
                '${booking.vendorName} confirmed your booking for ${booking.eventName}.',
            type: 'booking_confirmed',
            isRead: false,
            createdAt: DateTime.now(),
            metadata: {'bookingId': bookingId, 'vendorId': booking.vendorId},
          ),
        );
      }

      final notifiedOrganizers = <String>{};

      Future<void> notifyOrganizer(String organizerId, String eventId, String eventTitle) async {
        if (organizerId.isEmpty || notifiedOrganizers.contains(organizerId)) return;
        notifiedOrganizers.add(organizerId);
        await sendNotificationToUser(
          NotificationModel(
            id: '',
            userId: organizerId,
            title: 'Vendor Booking Confirmed',
            body:
                '${booking.vendorName} confirmed a booking for $eventTitle.',
            type: 'booking_confirmed',
            isRead: false,
            createdAt: DateTime.now(),
            metadata: {
              'eventId': eventId,
              'bookingId': bookingId,
              'vendorId': booking.vendorId,
            },
          ),
        );
      }

      if (booking.eventId.isNotEmpty) {
        final eventDoc = await _events.doc(booking.eventId).get();
        if (eventDoc.exists && eventDoc.data() != null) {
          final data = eventDoc.data()!;
          await notifyOrganizer(
            data['organizerId'] as String? ?? '',
            eventDoc.id,
            data['title'] as String? ?? booking.eventName,
          );
        }
      }

      final eventsSnap = await _events
          .where('vendorIds', arrayContains: booking.vendorId)
          .get();

      for (final eventDoc in eventsSnap.docs) {
        final organizerId = eventDoc.data()['organizerId'] as String? ?? '';
        final eventTitle = eventDoc.data()['title'] as String? ?? 'your event';
        await notifyOrganizer(organizerId, eventDoc.id, eventTitle);
      }
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update booking status', error, stackTrace);
    }
  }

  Future<void> createSponsorRequest(SponsorRequestModel req) async {
    try {
      final doc = req.id.isEmpty
          ? _sponsorRequests.doc()
          : _sponsorRequests.doc(req.id);
      await doc.set(req.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to create sponsor request', error, stackTrace);
    }
  }

  Stream<List<SponsorRequestModel>> getOrganizerSponsorRequests(
    String organizerId,
  ) {
    try {
      return _sponsorRequests
          .where('organizerId', isEqualTo: organizerId)
          .snapshots()
          .map(
            (snapshot) {
              final reqs = snapshot.docs
                  .map((doc) {
                    try {
                      return SponsorRequestModel.fromJson({
                        ...doc.data(),
                        'id': doc.id,
                      });
                    } catch (_) {
                      return null;
                    }
                  })
                  .whereType<SponsorRequestModel>()
                  .toList();
              reqs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return reqs;
            },
          )
          .handleError((Object error, StackTrace stackTrace) {
            _throwServiceError(
              'Failed to stream sponsor requests',
              error,
              stackTrace,
            );
          });
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get sponsor request stream',
        error,
        stackTrace,
      );
    }
  }

  Future<Map<String, dynamic>> getOrganizerAnalytics(String organizerId) async {
    try {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month);
      final nextMonthStart = DateTime(now.year, now.month + 1);

      final eventsSnapshot = await _events
          .where('organizerId', isEqualTo: organizerId)
          .get();
      final events = eventsSnapshot.docs
          .map((doc) => EventModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      final eventIds = events.map((event) => event.id).toSet();

      var totalTicketsSold = 0;
      var totalRevenue = 0.0;
      var revenueThisMonth = 0.0;

      for (final eventId in eventIds) {
        final ticketSnapshot = await _tickets
            .where('eventId', isEqualTo: eventId)
            .get();

        for (final doc in ticketSnapshot.docs) {
          final ticket = TicketModel.fromJson({...doc.data(), 'id': doc.id});
          if (ticket.status != TicketStatus.active) continue;

          totalTicketsSold += ticket.quantity;
          totalRevenue += ticket.totalAmount;

          final isPurchasedThisMonth =
              !ticket.purchaseDate.isBefore(monthStart) &&
              ticket.purchaseDate.isBefore(nextMonthStart);
          if (isPurchasedThisMonth) {
            revenueThisMonth += ticket.totalAmount;
          }
        }
      }

      final totalVendors = events
          .expand((event) => event.vendorIds)
          .toSet()
          .length;
      final eventsThisMonth = events.where((event) {
        return !event.createdAt.isBefore(monthStart) &&
            event.createdAt.isBefore(nextMonthStart);
      }).length;

      return {
        'totalEvents': events.length,
        'totalTicketsSold': totalTicketsSold,
        'totalRevenue': totalRevenue,
        'totalVendors': totalVendors,
        'eventsThisMonth': eventsThisMonth,
        'revenueThisMonth': revenueThisMonth,
      };
    } catch (error, stackTrace) {
      _throwServiceError(
        'Failed to get organizer analytics',
        error,
        stackTrace,
      );
    }
  }

  CollectionReference<Map<String, dynamic>> get eventsCollection => _events;
  CollectionReference<Map<String, dynamic>> get usersCollection => _users;
  CollectionReference<Map<String, dynamic>> get vendorsCollection => _vendors;

  // Stream all users for admin
  Stream<List<UserModel>> getAllUsers() {
    try {
      return _users.snapshots().map(
            (snapshot) => snapshot.docs
                .map((doc) => UserModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get all users', error, stackTrace);
    }
  }

  // Stream all events for admin
  Stream<List<EventModel>> getAllEvents() {
    try {
      return _events.snapshots().map((snapshot) {
        final events = <EventModel>[];
        for (final doc in snapshot.docs) {
          try {
            events.add(EventModel.fromJson({...doc.data(), 'id': doc.id}));
          } catch (_) {
            // Skip malformed documents so one bad event does not break the list.
          }
        }
        events.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return events;
      }).handleError((Object error, StackTrace stackTrace) {
        _throwServiceError('Failed to stream all events', error, stackTrace);
      });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get all events', error, stackTrace);
    }
  }

  Stream<List<SponsorRequestModel>> getAllSponsorRequests() {
    try {
      return _sponsorRequests.snapshots().map((snapshot) {
        final reqs = snapshot.docs
            .map(
              (doc) => SponsorRequestModel.fromJson({
                ...doc.data(),
                'id': doc.id,
              }),
            )
            .toList();
        reqs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return reqs;
      });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to stream sponsor requests', error, stackTrace);
    }
  }

  Future<void> updateSponsorRequestStatus(
    String requestId,
    SponsorRequestStatus status,
  ) async {
    try {
      final doc = await _sponsorRequests.doc(requestId).get();
      if (!doc.exists || doc.data() == null) {
        throw const FirestoreServiceException('Sponsor request not found');
      }

      await _sponsorRequests.doc(requestId).update({'status': status.name});

      final req = SponsorRequestModel.fromJson({...doc.data()!, 'id': doc.id});
      final isApproved = status == SponsorRequestStatus.accepted;
      await sendNotificationToUser(
        NotificationModel(
          id: '',
          userId: req.organizerId,
          title: isApproved ? 'Sponsorship Approved' : 'Sponsorship Declined',
          body: isApproved
              ? '${req.companyName} approved your sponsorship request for ${req.eventTitle}.'
              : '${req.companyName} declined your sponsorship request for ${req.eventTitle}.',
          type: isApproved ? 'sponsor_approved' : 'sponsor_rejected',
          isRead: false,
          createdAt: DateTime.now(),
          metadata: {
            'requestId': requestId,
            'eventId': req.eventId,
            'sponsorCompanyId': req.sponsorCompanyId,
          },
        ),
      );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update sponsor request', error, stackTrace);
    }
  }

  // Stream all vendors for admin
  Stream<List<VendorModel>> getAllVendors() {
    try {
      return _vendors.snapshots().map(
            (snapshot) => snapshot.docs
                .map((doc) => VendorModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get all vendors', error, stackTrace);
    }
  }

  // Admin stats
  Future<Map<String, dynamic>> getAdminStats() async {
    // TODO: tighten admin rules in production using Firebase Admin SDK or custom claims
    try {
      final usersSnap = await _users.get();
      final eventsSnap = await _events.get();
      final vendorsSnap = await _vendors.get();

      final totalUsers = usersSnap.docs.length;
      final totalEvents = eventsSnap.docs.length;
      final totalVendors = vendorsSnap.docs.length;

      int totalTicketsSold = 0;
      double totalRevenue = 0.0;
      final Map<String, int> eventsByCategory = {};

      for (final doc in eventsSnap.docs) {
        final event = EventModel.fromJson({...doc.data(), 'id': doc.id});
        
        // Accumulate stats for non-removed events
        if (doc.data()['isRemoved'] != true) {
          totalTicketsSold += event.ticketsSold + event.vipSold;
          totalRevenue += (event.ticketsSold * event.ticketPrice) + (event.vipSold * event.vipPrice);

          final categoryName = event.category.name;
          eventsByCategory[categoryName] = (eventsByCategory[categoryName] ?? 0) + 1;
        }
      }

      return {
        'totalUsers': totalUsers,
        'totalEvents': totalEvents,
        'totalVendors': totalVendors,
        'totalTicketsSold': totalTicketsSold,
        'totalRevenue': totalRevenue,
        'eventsByCategory': eventsByCategory,
      };
    } catch (error, stackTrace) {
      _throwServiceError('Failed to calculate admin stats', error, stackTrace);
    }
  }

  // Admin activity logs
  Future<void> logAdminActivity(String action, String targetType, String targetName, String adminId) async {
    try {
      await _adminActivityLog.add({
        'action': action,
        'targetType': targetType,
        'targetName': targetName,
        'adminId': adminId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (error, stackTrace) {
      _throwServiceError('Failed to log admin activity', error, stackTrace);
    }
  }

  Stream<List<Map<String, dynamic>>> getAdminActivityLogs({int limit = 20}) {
    try {
      return _adminActivityLog
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to stream admin activities', error, stackTrace);
    }
  }

  // Sponsor Companies
  Future<void> addSponsorCompany(SponsorCompanyModel company) async {
    try {
      final doc = company.id.isEmpty ? _sponsorCompanies.doc() : _sponsorCompanies.doc(company.id);
      await doc.set(company.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to add sponsor company', error, stackTrace);
    }
  }

  Stream<List<SponsorCompanyModel>> getSponsorCompanies() {
    try {
      return _sponsorCompanies.snapshots().map(
            (snapshot) => snapshot.docs
                .map((doc) => SponsorCompanyModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to stream sponsor companies', error, stackTrace);
    }
  }

  Future<void> updateSponsorCompany(String id, Map<String, dynamic> data) async {
    try {
      await _sponsorCompanies.doc(id).update(data);
    } catch (error, stackTrace) {
      _throwServiceError('Failed to update sponsor company', error, stackTrace);
    }
  }

  Future<void> deleteSponsorCompany(String id) async {
    try {
      await _sponsorCompanies.doc(id).delete();
    } catch (error, stackTrace) {
      _throwServiceError('Failed to delete sponsor company', error, stackTrace);
    }
  }

  // Notifications
  Future<void> sendNotificationToUser(NotificationModel notification) async {
    try {
      final doc = _firestore
          .collection('notifications')
          .doc(notification.userId)
          .collection('items')
          .doc();
      await doc.set(notification.copyWith(id: doc.id).toJson());
    } catch (error, stackTrace) {
      _throwServiceError('Failed to send notification', error, stackTrace);
    }
  }

  Stream<List<NotificationModel>> getUserNotifications(String userId) {
    try {
      return _firestore
          .collection('notifications')
          .doc(userId)
          .collection('items')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => NotificationModel.fromJson({...doc.data(), 'id': doc.id}))
                .toList(),
          );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to stream user notifications', error, stackTrace);
    }
  }

  Future<void> markNotificationAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(userId)
          .collection('items')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (error, stackTrace) {
      _throwServiceError('Failed to mark notification as read', error, stackTrace);
    }
  }

  Stream<int> getUnreadNotificationCount(String userId) {
    try {
      return _firestore
          .collection('notifications')
          .doc(userId)
          .collection('items')
          .where('isRead', isEqualTo: false)
          .snapshots()
          .map((snapshot) => snapshot.docs.length);
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get unread notification count', error, stackTrace);
    }
  }

  Stream<List<BookingModel>> getOwnerBookings(List<String> vendorIds) {
    if (vendorIds.isEmpty) return Stream.value([]);

    // Firestore limits whereIn to 10 IDs. Merge per-listing streams to avoid
    // composite indexes (whereIn + orderBy) and support any listing count.
    if (vendorIds.length == 1) {
      return getVendorBookings(vendorIds.first);
    }

    final limitedIds = vendorIds.length > 10 ? vendorIds.sublist(0, 10) : vendorIds;

    try {
      return _bookings.where('vendorId', whereIn: limitedIds).snapshots().map(
        (snapshot) {
          final bookings = snapshot.docs
              .map((doc) {
                try {
                  return BookingModel.fromJson({...doc.data(), 'id': doc.id});
                } catch (_) {
                  return null;
                }
              })
              .whereType<BookingModel>()
              .toList();
          bookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return bookings;
        },
      );
    } catch (error, stackTrace) {
      _throwServiceError('Failed to get owner bookings stream', error, stackTrace);
    }
  }

  Never _throwServiceError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    Error.throwWithStackTrace(
      FirestoreServiceException(message, error),
      stackTrace,
    );
  }
}
