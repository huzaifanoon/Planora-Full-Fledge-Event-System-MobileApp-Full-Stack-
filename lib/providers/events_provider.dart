import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/event_model.dart';
import 'auth_provider.dart';

typedef EventFilters = ({String? city, String? category});

final eventsProvider = StreamProvider.family<List<EventModel>, EventFilters>((
  ref,
  filters,
) {
  return ref
      .watch(firestoreServiceProvider)
      .getEvents(city: filters.city, category: filters.category);
});

final organizerEventsProvider = StreamProvider.family<List<EventModel>, String>(
  (ref, organizerId) {
    return ref.watch(firestoreServiceProvider).getOrganizerEvents(organizerId);
  },
);

final selectedEventProvider = StateProvider<EventModel?>((ref) => null);
