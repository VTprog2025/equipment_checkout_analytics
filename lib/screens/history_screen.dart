
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, Object?>> history = [];
  String selectedFilter = 'All';
  bool loading = true;

  final filters = ['All', 'Active', 'Returned', 'Overdue'];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    try {
      final records = await DatabaseHelper.getHistory();

      if (!mounted) return;
      setState(() {
        history = records;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load history: $error')),
      );
    }
  }

  List<Map<String, Object?>> get filteredHistory {
    if (selectedFilter == 'All') return history;

    return history.where(
          (record) => record['status'] == selectedFilter,
    ).toList();
  }

  Color statusColor(String status) {
    switch (status) {
      case 'Returned':
        return Colors.green;
      case 'Overdue':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  IconData statusIcon(String status) {
    switch (status) {
      case 'Returned':
        return Icons.check_circle;
      case 'Overdue':
        return Icons.warning;
      default:
        return Icons.schedule;
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = filteredHistory;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Checkout History',
                style: Theme.of(context).textTheme.titleLarge,
              ),

              DropdownButton<String>(
                value: selectedFilter,
                items: filters.map((filter) {
                  return DropdownMenuItem(
                    value: filter,
                    child: Text(filter),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedFilter = value);
                  }
                },
              ),

              IconButton(
                tooltip: 'Refresh History',
                onPressed: loadHistory,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Expanded(
            child: loading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : records.isEmpty
                ? Center(
              child: Text(
                selectedFilter == 'All'
                    ? 'No checkout history yet.'
                    : 'No $selectedFilter transactions found.',
              ),
            )
                : ListView.builder(
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                final status = record['status'] as String;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ListTile(
                      leading: Icon(
                        statusIcon(status),
                        color: statusColor(status),
                        size: 32,
                      ),
                      title: Text(
                        record['equipment_name'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Borrower: ${record['borrower_name']}',
                            ),
                            Text(
                              'Checkout: ${record['checkout_date']}',
                            ),
                            Text(
                              'Due: ${record['due_date']}',
                            ),
                            Text(
                              'Returned: ${record['return_date'] ?? 'Not yet'}',
                            ),
                            const SizedBox(height: 6),
                            Text(
                              status,
                              style: TextStyle(
                                color: statusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
