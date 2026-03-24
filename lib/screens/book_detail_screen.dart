import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/book_service.dart';
import '../services/exchange_service.dart';
import '../services/user_service.dart';

class BookDetailScreen extends StatefulWidget {
  final String bookId;

  const BookDetailScreen({super.key, required this.bookId});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final BookService _bookService = BookService();
  final ExchangeService _exchangeService = ExchangeService();
  final UserService _userService = UserService();
  int _userTokens = 0;
  bool _isRequesting = false;

  Future<void> _loadTokens() async {
    final tokens = await _userService.getTokenBalance();
    if (mounted) setState(() => _userTokens = tokens);
  }

  Future<void> _requestExchange() async {
    final book = await _bookService.getBookById(widget.bookId);
    if (book == null) return;
    if (book.status != 'available') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This book is no longer available')),
        );
      }
      return;
    }

    setState(() => _isRequesting = true);

    try {
      await _exchangeService.createExchangeRequest(
        bookId: book.id,
        bookTitle: book.title,
        bookImageUrl: book.imageUrl,
        tokenPrice: book.tokenPrice,
        ownerId: book.ownerId,
        ownerName: book.ownerName,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Exchange request sent!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRequesting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request failed: $e')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadTokens();
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Details'),
      ),
      body: FutureBuilder(
        future: _bookService.getBookById(widget.bookId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final book = snapshot.data!;
          if (book == null) {
            return const Center(child: Text('Book not found'));
          }

          final canRequest = currentUid != null &&
              currentUid != book.ownerId &&
              book.status == 'available';
          final hasEnoughTokens = _userTokens >= book.tokenPrice;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image
                AspectRatio(
                  aspectRatio: 1,
                  child: Image.network(
                    book.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.image_not_supported, size: 64),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        book.author,
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _badge(book.condition, Colors.blue),
                          const SizedBox(width: 8),
                          _badge('${book.tokenPrice} tokens', Colors.amber),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Owner: ${book.ownerName}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      if (book.description.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          book.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (canRequest) ...[
                        if (!hasEnoughTokens)
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.orange.shade800),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'You need ${book.tokenPrice} tokens (you have $_userTokens)',
                                    style: TextStyle(color: Colors.orange.shade900),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: (hasEnoughTokens && !_isRequesting)
                                ? _requestExchange
                                : null,
                            child: _isRequesting
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Request Exchange'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color.withOpacity(0.9),
        ),
      ),
    );
  }
}
