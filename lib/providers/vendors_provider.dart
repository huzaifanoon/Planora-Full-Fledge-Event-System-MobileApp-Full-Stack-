import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/vendor_model.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

typedef VendorFilters = ({String? category, String? city});

final vendorsProvider = StreamProvider.family<List<VendorModel>, VendorFilters>(
  (ref, filters) {
    return ref
        .watch(firestoreServiceProvider)
        .getVendors(category: filters.category, city: filters.city);
  },
);

final selectedVendorProvider = StateProvider<VendorModel?>((ref) => null);

final organizersProvider = StreamProvider<List<UserModel>>((ref) {
  return ref.watch(firestoreServiceProvider).getOrganizers();
});
