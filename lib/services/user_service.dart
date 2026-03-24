import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream user document (for tokens, etc.)
  Stream<Map<String, dynamic>?> getUserStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists) return doc.data();
      return null;
    });
  }

  /// Get token balance (one-time)
  Future<int> getTokenBalance() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return 0;
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return (doc.data()?['tokens'] ?? 0) as int;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }
}
