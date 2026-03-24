import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'cloudinary_service.dart';

/// Book model
class BookModel {
  final String id;
  final String title;
  final String author;
  final String description;
  final String condition;
  final int tokenPrice;
  final String imageUrl;
  final String ownerId;
  final String ownerName;
  final String status;
  final DateTime? createdAt;

  BookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.condition,
    required this.tokenPrice,
    required this.imageUrl,
    required this.ownerId,
    required this.ownerName,
    required this.status,
    this.createdAt,
  });

  factory BookModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['createdAt'];
    return BookModel(
      id: doc.id,
      title: data['title'] ?? '',
      author: data['author'] ?? '',
      description: data['description'] ?? '',
      condition: data['condition'] ?? 'Good',
      tokenPrice: (data['tokenPrice'] ?? 0) as int,
      imageUrl: data['imageUrl'] ?? '',
      ownerId: data['ownerId'] ?? '',
      ownerName: data['ownerName'] ?? '',
      status: data['status'] ?? 'available',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class BookService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream of available books (status == "available")
  Stream<List<BookModel>> getAvailableBooks() {
    // remove server-side ordering to avoid composite index requirement;
    // we'll sort locally by createdAt descending.
    return _firestore
        .collection('books')
        .where('status', isEqualTo: 'available')
        .snapshots()
        .map((snapshot) {
          final books = snapshot.docs
              .map((doc) => BookModel.fromFirestore(doc))
              .toList();
          books.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return books;
        });
  }

  /// Stream of available books filtered by search query
  Stream<List<BookModel>> searchAvailableBooks(String query) {
    if (query.trim().isEmpty) {
      return getAvailableBooks();
    }
    final lower = query.toLowerCase().trim();
    return _firestore
        .collection('books')
        .where('status', isEqualTo: 'available')
        .snapshots()
        .map((snapshot) {
      final books =
          snapshot.docs.map((doc) => BookModel.fromFirestore(doc)).toList();
      // sort locally and then filter
      books.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return books
          .where((b) =>
              b.title.toLowerCase().contains(lower) ||
              b.author.toLowerCase().contains(lower))
          .toList();
    });
  }

  /// Get single book by ID
  Future<BookModel?> getBookById(String bookId) async {
    try {
      final doc = await _firestore.collection('books').doc(bookId).get();
      if (doc.exists) {
        return BookModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// Upload book: image to Cloudinary, then save to Firestore
  Future<void> uploadBook({
    required String title,
    required String author,
    required String description,
    required String condition,
    required int tokenPrice,
    required File imageFile,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Not signed in');

      // Upload image to Cloudinary
      final imageUrl = await CloudinaryService.uploadImage(imageFile);
      if (imageUrl == null || imageUrl.isEmpty) {
        throw Exception('Image upload failed');
      }

      await _firestore.collection('books').add({
        'title': title,
        'author': author,
        'description': description,
        'condition': condition,
        'tokenPrice': tokenPrice,
        'imageUrl': imageUrl,
        'ownerId': user.uid,
        'ownerName': user.displayName ?? 'Unknown',
        'status': 'available',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Stream of books owned by current user
  Stream<List<BookModel>> getMyBooks() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore
        .collection('books')
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final books = snapshot.docs
              .map((doc) => BookModel.fromFirestore(doc))
              .toList();
          books.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return books;
        });
  }
}
