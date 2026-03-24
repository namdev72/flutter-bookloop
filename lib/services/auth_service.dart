import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Handles Google Sign-In and Firestore user creation/update.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // google_sign_in is now a singleton; calls use GoogleSignIn.instance
  // We keep this field for legacy compatibility but it's unused.
  //final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Sign in with Google. Creates or updates user in Firestore.
  Future<UserCredential?> signInWithGoogle() async {
  try {
    final GoogleSignInAccount? googleUser =
        await GoogleSignIn().signIn();

    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential =
        await _auth.signInWithCredential(credential);

    if (userCredential.user != null) {
      await _ensureUserInFirestore(userCredential.user!);
    }

    return userCredential;
  } catch (e) {
    rethrow;
  }
}

  /// Sign in using email and password.  If successful ensures Firestore record.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final User? user = credential.user;
    if (user != null) {
      await _ensureUserInFirestore(user);
    }
    return credential;
  }

  /// Register a new user via email/password and create Firestore document.
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    final UserCredential credential =
        await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final User? user = credential.user;
    if (user != null) {
      await _ensureUserInFirestore(user);
    }
    return credential;
  }

  /// Ensure user exists in Firestore. Create if new, update lastLogin if existing.
  Future<void> _ensureUserInFirestore(User user) async {
    final usersRef = _firestore.collection('users').doc(user.uid);
    final doc = await usersRef.get();
    final now = FieldValue.serverTimestamp();

    if (doc.exists) {
      // Update lastLogin only
      await usersRef.update({'lastLogin': now});
    } else {
      // Create new user document with default 100 tokens
      await usersRef.set({
        'uid': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'photoUrl': user.photoURL ?? '',
        'tokens': 100,
        'createdAt': now,
        'lastLogin': now,
      });
    }
  }

  /// Sign out from Firebase and Google
  Future<void> signOut() async {
    try {
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      rethrow;
    }
  }

  /// Get current Firebase user
  User? get currentUser => _auth.currentUser;
}
