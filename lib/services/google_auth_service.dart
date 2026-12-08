import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// What happened when the user tried to sign in with Google.
class GoogleSignInOutcome {
  final bool success;
  final bool cancelled;
  final String? message;

  const GoogleSignInOutcome.success()
      : success = true,
        cancelled = false,
        message = null;

  const GoogleSignInOutcome.cancelled()
      : success = false,
        cancelled = true,
        message = null;

  const GoogleSignInOutcome.failed(this.message)
      : success = false,
        cancelled = false;
}

/// Google sign-up / login for PC Store.
///
/// Flow: Google account picker -> Google ID token -> Firebase Authentication
/// -> create the customer's `users/{uid}` document if it does not exist yet.
/// After that, AuthGate in main.dart takes over (blocked / deleted / staff /
/// customer checks), exactly like an email-and-password login.
class GoogleAuthService {
  /// Normally leave this empty: the Web client ID is read from
  /// google-services.json. Only if Google sign-in complains that
  /// "serverClientId must be provided", paste the Web client ID here
  /// (Firebase Console > Authentication > Sign-in method > Google >
  /// Web SDK configuration).
  static const String serverClientId = '';

  static Future<void>? _initialization;

  /// google_sign_in 7.x must be initialised exactly once before any other call.
  static Future<void> _ensureInitialized() async {
    _initialization ??= GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );

    try {
      await _initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  /// Opens the Google account picker and signs the user in to Firebase.
  /// Never throws; check the returned [GoogleSignInOutcome].
  static Future<GoogleSignInOutcome> signIn() async {
    try {
      await _ensureInitialized();

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null) {
        return const GoogleSignInOutcome.failed(
          'Google did not return a sign-in token. Please try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final user = userCredential.user;

      if (user == null) {
        return const GoogleSignInOutcome.failed(
          'Google sign-in failed. Please try again.',
        );
      }

      await _createCustomerProfileIfMissing(user);

      return const GoogleSignInOutcome.success();
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
          return const GoogleSignInOutcome.cancelled();
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          debugPrint('Google sign-in configuration problem: $e');
          return const GoogleSignInOutcome.failed(
            'Google sign-in is not set up correctly. Check the SHA-1 '
            'fingerprint and google-services.json in Firebase.',
          );
        case GoogleSignInExceptionCode.interrupted:
          return const GoogleSignInOutcome.failed(
            'Google sign-in was interrupted. Please try again.',
          );
        default:
          debugPrint('Google sign-in error: $e');
          return const GoogleSignInOutcome.failed(
            'Google sign-in failed. Please try again.',
          );
      }
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'account-exists-with-different-credential':
          return const GoogleSignInOutcome.failed(
            'An account with this email already exists. '
            'Please log in with your email and password instead.',
          );
        case 'network-request-failed':
          return const GoogleSignInOutcome.failed(
            'Please check your internet connection.',
          );
        case 'user-disabled':
          return const GoogleSignInOutcome.failed(
            'This account has been disabled.',
          );
        default:
          return GoogleSignInOutcome.failed(
            'Google sign-in failed: ${e.message ?? e.code}',
          );
      }
    } catch (e) {
      debugPrint('Google sign-in unexpected error: $e');
      return const GoogleSignInOutcome.failed(
        'Something went wrong. Please try again.',
      );
    }
  }

  /// First Google login = sign-up: create the same kind of customer document
  /// that the email sign-up form creates. Existing users (customers or staff)
  /// are left untouched.
  static Future<void> _createCustomerProfileIfMissing(User user) async {
    try {
      final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final snapshot = await ref.get();

      if (snapshot.exists) return;

      final displayName = user.displayName?.trim() ?? '';
      final email = user.email ?? '';

      await ref.set({
        'uid': user.uid,
        'fullName': displayName.isNotEmpty
            ? displayName
            : (email.contains('@') ? email.split('@').first : 'Customer'),
        'email': user.email,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // The login itself already worked, so do not fail the whole sign-in.
      debugPrint('Could not create the customer profile: $e');
    }
  }

  /// True when the account signed in with Google and has no password.
  /// Such users cannot use the "change password / change email" screens,
  /// which re-authenticate with a password.
  static bool isGoogleOnly(User? user) {
    if (user == null) return false;

    final providers = user.providerData.map((p) => p.providerId).toList();

    return providers.contains('google.com') && !providers.contains('password');
  }

  /// Logs out of Firebase, and also out of Google when the user used Google,
  /// so the account picker is shown again next time.
  static Future<void> signOut() async {
    final user = FirebaseAuth.instance.currentUser;
    final usedGoogle =
        user?.providerData.any((p) => p.providerId == 'google.com') ?? false;

    if (usedGoogle) {
      try {
        await _ensureInitialized();
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('Google sign-out skipped: $e');
      }
    }

    await FirebaseAuth.instance.signOut();
  }
}
