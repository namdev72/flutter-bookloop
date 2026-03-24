import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Chat message model
class ChatMessage {
  final String senderId;
  final String text;
  final DateTime? timestamp;

  ChatMessage({
    required this.senderId,
    required this.text,
    this.timestamp,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['timestamp'];
    return ChatMessage(
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      timestamp: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream messages for an exchange (chats/{exchangeId}/messages)
  Stream<List<ChatMessage>> getMessages(String exchangeId) {
    return _firestore
        .collection('chats')
        .doc(exchangeId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromFirestore(doc))
            .toList());
  }

  /// Send a message
  Future<void> sendMessage(String exchangeId, String text) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Not signed in');
      if (text.trim().isEmpty) return;

      await _firestore
          .collection('chats')
          .doc(exchangeId)
          .collection('messages')
          .add({
        'senderId': user.uid,
        'text': text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }
}
