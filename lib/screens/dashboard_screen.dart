import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/exchange_service.dart';
import '../services/book_service.dart';
import '../services/user_service.dart';
import 'chat_screen.dart';
import 'books_listed_screen.dart';
import 'my_requests_screen.dart';
import 'incoming_requests_screen.dart';
import 'completed_requests_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthService _authService = AuthService();
  final BookService _bookService = BookService();
  final ExchangeService _exchangeService = ExchangeService();
  final UserService _userService = UserService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: Column(
        children: [
          // Top stats cards
          StreamBuilder(
            stream: _userService.getUserStream(),
            builder: (context, userSnapshot) {
              final tokens = (userSnapshot.data?['tokens'] ?? 0) as int;
              return StreamBuilder(
                stream: _bookService.getMyBooks(),
                builder: (context, booksSnapshot) {
                  final booksCount = booksSnapshot.data?.length ?? 0;
                  return StreamBuilder(
                    stream: _exchangeService.getMyRequests(),
                    builder: (context, myReqSnapshot) {
                      final myReqs = myReqSnapshot.data?.length ?? 0;
                      return StreamBuilder(
                        stream: _exchangeService.getIncomingRequests(),
                        builder: (context, incSnapshot) {
                          final incReqs = incSnapshot.data?.length ?? 0;
                          return _buildStatsRow(
                            tokens,
                            booksCount,
                            myReqs,
                            incReqs,
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  leading: const Icon(Icons.menu_book),
                  title: const Text('Books Listed'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BooksListedScreen(),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.send),
                  title: const Text('My Requests'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyRequestsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.inbox),
                  title: const Text('Incoming Requests'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const IncomingRequestsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: const Text('Completed Exchanges'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // reuse incoming screen or create a new one if desired
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CompletedScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(int tokens, int books, int myReqs, int incReqs) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade100,
      child: Row(
        children: [
          Expanded(
            child: _statCard('Tokens', '$tokens', Icons.monetization_on, Colors.amber),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _statCard('Books Listed', '$books', Icons.menu_book, Colors.brown),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _statCard('My Requests', '$myReqs', Icons.send, Colors.blue),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _statCard('Incoming', '$incReqs', Icons.inbox, Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // class and widget closing braces
}


