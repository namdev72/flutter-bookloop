import 'package:flutter/material.dart';

import '../services/exchange_service.dart';
import 'chat_screen.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  final ExchangeService _exchangeService = ExchangeService();

  void _openChat(String exchangeId) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(exchangeId: exchangeId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Requests')),
      body: StreamBuilder<List<ExchangeModel>>(
        stream: _exchangeService.getMyRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          final list = snapshot.data ?? [];
          if (list.isEmpty) return const Center(child: Text('No requests made'));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final e = list[i];
              final isAccepted = e.status == 'accepted';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: (e.bookImageUrl != null && e.bookImageUrl!.isNotEmpty)
                      ? Image.network(e.bookImageUrl!, width: 56, height: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                      : const Icon(Icons.menu_book),
                  title: Text(e.bookTitle),
                  subtitle: Text('Owner: ${e.ownerName} • ${e.tokenPrice} tokens'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(label: Text(e.status)),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: isAccepted ? () => _openChat(e.id) : null,
                        icon: const Icon(Icons.chat),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
