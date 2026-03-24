import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Exchange model
class ExchangeModel {
  final String id;
  final String bookId;
  final String bookTitle;
  final String? bookImageUrl;
  final int tokenPrice;
  final String requesterId;
  final String requesterName;
  final String ownerId;
  final String ownerName;
  final String status;
  final DateTime? createdAt;

  ExchangeModel({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    this.bookImageUrl,
    required this.tokenPrice,
    required this.requesterId,
    required this.requesterName,
    required this.ownerId,
    required this.ownerName,
    required this.status,
    this.createdAt,
  });

  factory ExchangeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['createdAt'];
    return ExchangeModel(
      id: doc.id,
      bookId: data['bookId'] ?? '',
      bookTitle: data['bookTitle'] ?? '',
      bookImageUrl: data['bookImageUrl'],
      tokenPrice: (data['tokenPrice'] ?? 0) as int,
      requesterId: data['requesterId'] ?? '',
      requesterName: data['requesterName'] ?? '',
      ownerId: data['ownerId'] ?? '',
      ownerName: data['ownerName'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class ExchangeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // single source of truth for collection name
  static const String collection = 'requests';

  /// Create exchange request (status: pending)
  Future<void> createExchangeRequest({
    required String bookId,
    required String bookTitle,
    required String? bookImageUrl,
    required int tokenPrice,
    required String ownerId,
    required String ownerName,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Not signed in');

      await _firestore.collection(collection).add({
        'bookId': bookId,
        'bookTitle': bookTitle,
        'bookImageUrl': bookImageUrl,
        'tokenPrice': tokenPrice,
        'requesterId': user.uid,
        'requesterName': user.displayName ?? 'Unknown',
        'ownerId': ownerId,
        'ownerName': ownerName,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Accept exchange - Firestore transaction: deduct tokens, add to owner, update book & exchange
  Future<void> acceptExchange(String exchangeId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        // 1. Get exchange
        final exchangeRef = _firestore.collection(collection).doc(exchangeId);
        final exchangeDoc = await transaction.get(exchangeRef);
        if (!exchangeDoc.exists) throw Exception('Exchange not found');

        final ex = exchangeDoc.data()!;
        final bookId = ex['bookId'] as String? ?? '';
        final tokenPrice = (ex['tokenPrice'] ?? 0) as int;
        final requesterId = ex['requesterId'] as String? ?? '';
        final ownerId = ex['ownerId'] as String? ?? '';

        if (tokenPrice <= 0 || requesterId.isEmpty || ownerId.isEmpty) {
          throw Exception('Invalid exchange data');
        }

        // 2. Get requester and owner
        final requesterRef = _firestore.collection('users').doc(requesterId);
        final ownerRef = _firestore.collection('users').doc(ownerId);
        final bookRef = _firestore.collection('books').doc(bookId);

        final requesterDoc = await transaction.get(requesterRef);
        final ownerDoc = await transaction.get(ownerRef);
        final bookDoc = await transaction.get(bookRef);

        if (!requesterDoc.exists || !ownerDoc.exists || !bookDoc.exists) {
          throw Exception('Required document not found');
        }

        final requesterTokens = (requesterDoc.data()!['tokens'] ?? 0) as int;
        if (requesterTokens < tokenPrice) {
          throw Exception('Requester does not have enough tokens');
        }

        // 3. Update requester: deduct tokens
        transaction.update(requesterRef, {
          'tokens': requesterTokens - tokenPrice,
        });

        // 4. Update owner: add tokens
        final ownerTokens = (ownerDoc.data()!['tokens'] ?? 0) as int;
        transaction.update(ownerRef, {
          'tokens': ownerTokens + tokenPrice,
        });

        // 5. Update book: status = exchanged
        transaction.update(bookRef, {'status': 'exchanged'});

        // 6. Update exchange: status = accepted
        transaction.update(exchangeRef, {'status': 'accepted'});
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Reject exchange
  Future<void> rejectExchange(String exchangeId) async {
    try {
      await _firestore.collection(collection).doc(exchangeId).update({
        'status': 'rejected',
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Stream: my requests (where requesterId == current user)
  Stream<List<ExchangeModel>> getMyRequests() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore
      .collection(collection)
        .where('requesterId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ExchangeModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      return list;
    });
  }

  /// Stream: incoming requests (where ownerId == current user)
  Stream<List<ExchangeModel>> getIncomingRequests() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore
      .collection(collection)
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ExchangeModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final at = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
      return list;
    });
  }

  /// Stream: completed exchanges (approved or rejected) for current user
  Stream<List<ExchangeModel>> getCompletedExchanges() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore
        .collection(collection)
        .where('status', whereIn: ['accepted', 'rejected'])
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((d) => ExchangeModel.fromFirestore(d))
          .where((e) => e.requesterId == uid || e.ownerId == uid)
          .toList();
      list.sort((a, b) {
        final at = a.createdAt ?? DateTime(0);
        final bt = b.createdAt ?? DateTime(0);
        return bt.compareTo(at);
      });
      return list;
    });
  }

  /// Get exchange by ID
  Future<ExchangeModel?> getExchangeById(String exchangeId) async {
    try {
      final doc =
          await _firestore.collection('exchanges').doc(exchangeId).get();
      if (doc.exists) {
        return ExchangeModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}
