import 'package:flutter/material.dart';

import '../services/exchange_service.dart';
import 'chat_screen.dart';

class IncomingRequestsScreen extends StatefulWidget {
  const IncomingRequestsScreen({super.key});

  @override
  State<IncomingRequestsScreen> createState() => _IncomingRequestsScreenState();
}

class _IncomingRequestsScreenState extends State<IncomingRequestsScreen> {
  final ExchangeService _exchangeService = ExchangeService();

  Future<void> _accept(String id) async {
    try {
      await _exchangeService.acceptExchange(id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request accepted')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Accept failed: $e')));
    }
  }

  Future<void> _reject(String id) async {
    try {
      await _exchangeService.rejectExchange(id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request rejected')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reject failed: $e')));
    }
  }

  void _openChat(String exchangeId) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(exchangeId: exchangeId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incoming Requests')),
      body: StreamBuilder<List<ExchangeModel>>(
        stream: _exchangeService.getIncomingRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) return const Center(child: Text('No incoming requests'));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final e = list[i];
              final isPending = e.status == 'pending';
              final isAccepted = e.status == 'accepted';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (e.bookImageUrl != null && e.bookImageUrl!.isNotEmpty)
                            Image.network(e.bookImageUrl!, width: 64, height: 90, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                          else
                            Container(width: 64, height: 90, color: Colors.grey.shade200, child: const Icon(Icons.menu_book)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.bookTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                Text('Requester: ${e.requesterName}'),
                                const SizedBox(height: 6),
                                Chip(label: Text(e.status)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => _reject(e.id),
                            icon: const Icon(Icons.close),
                            label: const Text('Reject'),
                            style: TextButton.styleFrom(foregroundColor: Colors.red),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: isAccepted ? () => _openChat(e.id) : null,
                            icon: const Icon(Icons.message),
                            label: const Text('Chat'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: isPending ? () => _accept(e.id) : null,
                            icon: const Icon(Icons.check),
                            label: const Text('Accept'),
                          ),
                        ],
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
