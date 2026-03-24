import 'package:flutter/material.dart';

import '../services/book_service.dart';

class BooksListedScreen extends StatelessWidget {
  const BooksListedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BookService bookService = BookService();

    return Scaffold(
      appBar: AppBar(title: const Text('Books Listed')),
      body: StreamBuilder<List<BookModel>>(
        stream: bookService.getMyBooks(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          final books = snapshot.data ?? [];
          if (books.isEmpty) return const Center(child: Text('You have not listed any books'));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: books.length,
            itemBuilder: (context, i) {
              final b = books[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: (b.imageUrl.isNotEmpty)
                      ? Image.network(b.imageUrl, width: 56, height: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                      : const Icon(Icons.menu_book),
                  title: Text(b.title),
                  subtitle: Text('${b.author} • ${b.tokenPrice} tokens'),
                  trailing: Chip(label: Text(b.status)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
