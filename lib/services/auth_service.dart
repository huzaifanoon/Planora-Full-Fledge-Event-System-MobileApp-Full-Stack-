import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';

class AuthServiceException implements Exception {
  const AuthServiceException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthServiceException: $message';
}

class GoogleSignInResult {
  const GoogleSignInResult({
    required this.credential,
    required this.isNewUser,
  });

  final UserCredential credential;
  final bool isNewUser;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static bool _isGoogleInitialized = false;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<UserCredential> signUpWithEmail(
    String email,
    String password,
    String name,
    String phone,
    UserRole role,
    String city,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await credential.user?.sendEmailVerification();

      final user = credential.user;
      if (user == null) {
        throw const AuthServiceException('Unable to create your account.');
      }

      await user.updateDisplayName(name.trim());

      final userModel = UserModel(
        id: user.uid,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        profileImageUrl: '',
        role: role,
        city: city.trim(),
        bio: '',
        createdAt: DateTime.now(),
        isVerified: user.emailVerified,
      );

      await _users.doc(user.uid).set(userModel.toJson());
      return credential;
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      _throwServiceError(
        'Sign up failed. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      _throwServiceError(
        'Sign in failed. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  /// [deferProfileCreation] — when true (sign-up flow), Firestore profile is not
  /// created until [completeGoogleProfile] is called with role and city.
  Future<GoogleSignInResult> signInWithGoogle({bool deferProfileCreation = false}) async {
    try {
      await _initializeGoogleSignIn();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AuthServiceException(
          'Google sign-in is not available on this platform.',
        );
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        throw const AuthServiceException('Google sign-in failed.');
      }

      final userDoc = _users.doc(user.uid);
      final snapshot = await userDoc.get();
      final isNewUser = !snapshot.exists;

      if (snapshot.exists) {
        await userDoc.update({
          'name': user.displayName ?? googleUser.displayName ?? '',
          'email': user.email ?? googleUser.email,
          'profileImageUrl': user.photoURL ?? googleUser.photoUrl ?? '',
          'isVerified': user.emailVerified,
        });
      } else if (!deferProfileCreation) {
        await _writeGoogleUserProfile(
          user: user,
          googleUser: googleUser,
          role: UserRole.attendee,
          city: '',
        );
      }

      return GoogleSignInResult(
        credential: userCredential,
        isNewUser: isNewUser,
      );
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } on GoogleSignInException catch (error, stackTrace) {
      _throwServiceError(_mapGoogleSignInError(error), error, stackTrace);
    } catch (error, stackTrace) {
      if (error is AuthServiceException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      _throwServiceError(
        'Google sign-in failed. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<void> completeGoogleProfile({
    required UserRole role,
    required String city,
    String phone = '',
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthServiceException('Please sign in with Google again.');
      }

      final userDoc = _users.doc(user.uid);
      if ((await userDoc.get()).exists) {
        await userDoc.update({
          'role': role.name,
          'city': city.trim(),
          if (phone.trim().isNotEmpty) 'phone': phone.trim(),
        });
        return;
      }

      await _writeGoogleUserProfile(
        user: user,
        googleUser: null,
        role: role,
        city: city.trim(),
        phone: phone.trim(),
      );
    } catch (error, stackTrace) {
      if (error is AuthServiceException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      _throwServiceError(
        'Could not complete Google sign-up. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<void> _writeGoogleUserProfile({
    required User user,
    required GoogleSignInAccount? googleUser,
    required UserRole role,
    required String city,
    String phone = '',
  }) async {
    final userModel = UserModel(
      id: user.uid,
      name: user.displayName ?? googleUser?.displayName ?? 'Planora User',
      email: user.email ?? googleUser?.email ?? '',
      phone: phone.isNotEmpty ? phone : (user.phoneNumber ?? ''),
      profileImageUrl: user.photoURL ?? googleUser?.photoUrl ?? '',
      role: role,
      city: city,
      bio: '',
      createdAt: DateTime.now(),
      isVerified: user.emailVerified,
    );
    await _users.doc(user.uid).set(userModel.toJson());
  }

  Future<void> signOut() async {
    try {
      await Future.wait([_auth.signOut(), _signOutGoogleIfInitialized()]);
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      _throwServiceError(
        'Sign out failed. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      _throwServiceError(
        'Could not send password reset email.',
        error,
        stackTrace,
      );
    }
  }

  User? getCurrentUser() => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> updatePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final user = _auth.currentUser;
      final email = user?.email;

      if (user == null || email == null) {
        throw const AuthServiceException('Please sign in again to continue.');
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      if (error is AuthServiceException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      _throwServiceError(
        'Could not update password. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthServiceException('Please sign in again to continue.');
      }

      await _users.doc(user.uid).delete();
      await user.delete();
      await _signOutGoogleIfInitialized();
    } on FirebaseAuthException catch (error, stackTrace) {
      _throwAuthError(error, stackTrace);
    } catch (error, stackTrace) {
      if (error is AuthServiceException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      _throwServiceError(
        'Could not delete account. Please try again.',
        error,
        stackTrace,
      );
    }
  }

  Future<void> _initializeGoogleSignIn() async {
    if (_isGoogleInitialized) return;

    await GoogleSignIn.instance.initialize();
    _isGoogleInitialized = true;
  }

  Future<void> _signOutGoogleIfInitialized() async {
    if (!_isGoogleInitialized) return;
    await GoogleSignIn.instance.signOut();
  }

  String _mapGoogleSignInError(GoogleSignInException error) {
    return switch (error.code) {
      GoogleSignInExceptionCode.canceled => 'Google sign-in was cancelled.',
      GoogleSignInExceptionCode.interrupted =>
        'Google sign-in was interrupted. Please try again.',
      GoogleSignInExceptionCode.uiUnavailable =>
        'Google sign-in is not available right now.',
      _ => 'Google sign-in failed. Please try again.',
    };
  }

  Never _throwAuthError(FirebaseAuthException error, StackTrace stackTrace) {
    Error.throwWithStackTrace(
      AuthServiceException(_mapAuthError(error), error),
      stackTrace,
    );
  }

  Never _throwServiceError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    Error.throwWithStackTrace(AuthServiceException(message, error), stackTrace);
  }

  String _mapAuthError(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'Please enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account was found for this email.',
      'wrong-password' => 'The password is incorrect.',
      'invalid-credential' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Please choose a stronger password.',
      'operation-not-allowed' => 'This sign-in method is not enabled.',
      'requires-recent-login' => 'Please sign in again to continue.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' =>
        'Network error. Please check your connection.',
      'credential-already-in-use' =>
        'This Google account is already linked elsewhere.',
      'account-exists-with-different-credential' =>
        'An account already exists with a different sign-in method.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}
