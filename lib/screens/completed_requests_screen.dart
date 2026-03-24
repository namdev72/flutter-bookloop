import 'package:flutter/material.dart';

import '../services/exchange_service.dart';

class CompletedScreen extends StatefulWidget {
  const CompletedScreen({super.key});

  @override
  State<CompletedScreen> createState() => _CompletedScreenState();
}

class _CompletedScreenState extends State<CompletedScreen> {
  final ExchangeService _exchangeService = ExchangeService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Completed Exchanges')),
      body: StreamBuilder<List<ExchangeModel>>(
        stream: _exchangeService.getCompletedExchanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) {
            return const Center(child: Text('No completed exchanges'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final e = list[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: (e.bookImageUrl != null && e.bookImageUrl!.isNotEmpty)
                      ? Image.network(e.bookImageUrl!, width: 56, height: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image))
                      : const Icon(Icons.menu_book),
                  title: Text(e.bookTitle),
                  subtitle: Text('Status: ${e.status}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
