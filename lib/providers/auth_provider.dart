import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final firestoreServiceProvider = Provider<FirestoreService>(
  (ref) => FirestoreService(),
);

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

final currentUserProvider = StreamProvider<UserModel?>((ref) async* {
  final authUser = await ref.watch(authStateProvider.future);

  if (authUser == null) {
    yield null;
    return;
  }

  yield* ref.watch(firestoreServiceProvider).getUser(authUser.uid);
});
