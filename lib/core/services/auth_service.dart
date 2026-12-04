import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/models/device_owner.dart';
import '../error/failures.dart';
import '../logging/log.dart';

/// Thin wrapper over FirebaseAuth + GoogleSignIn (7.x API).
///
/// On Android the web OAuth client ID is read from google-services.json, so
/// [GoogleSignIn.initialize] needs no arguments.
class AuthService {
  AuthService(this._firebaseAuth, this._googleSignIn);

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _init;

  Future<void> _ensureInitialized() => _init ??= _googleSignIn.initialize();

  DeviceOwner? get currentUser => _toOwner(_firebaseAuth.currentUser);

  Future<DeviceOwner> signInWithGoogle() async {
    await _ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const SignInFailure('Google did not return an ID token.');
      }
      final result = await _firebaseAuth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      final owner = _toOwner(result.user);
      if (owner == null) {
        throw const SignInFailure('Firebase returned no user.');
      }
      return owner;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelled();
      }
      log.e('Google sign-in failed', error: e);
      throw SignInFailure('Google sign-in failed (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      log.e('Firebase sign-in failed', error: e);
      throw SignInFailure(e.message ?? 'Firebase sign-in failed (${e.code}).');
    }
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await Future.wait([_googleSignIn.signOut(), _firebaseAuth.signOut()]);
  }

  static DeviceOwner? _toOwner(User? user) {
    if (user == null) return null;
    return DeviceOwner(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}
