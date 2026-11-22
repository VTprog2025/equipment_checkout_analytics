
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class CheckoutsScreen extends StatefulWidget {
  const CheckoutsScreen({super.key});

  @override
  State<CheckoutsScreen> createState() => _CheckoutsScreenState();
}

class _CheckoutsScreenState extends State<CheckoutsScreen> {
  List<Map<String, Object?>> checkouts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCheckouts();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> loadCheckouts() async {
    try {
      final records = await DatabaseHelper.getHistory();

      if (!mounted) return;
      setState(() {
        checkouts = records.where(
              (record) => record['return_date'] == null,
        ).toList();
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(error.toString());
    }
  }

  Future<void> showCheckoutForm() async {
    try {
      final equipment = await DatabaseHelper.getEquipment();
      final borrowers = await DatabaseHelper.getBorrowers();

      if (!mounted) return;

      final available = equipment.where(
            (item) => item['availability'] == 'Available',
      ).toList();

      if (borrowers.isEmpty) {
        showMessage('Register a borrower before creating a checkout.');
        return;
      }

      if (available.isEmpty) {
        showMessage('No available equipment to check out.');
        return;
      }

      int? selectedEquipment;
      int? selectedBorrower;

      DateTime checkoutDate = DateTime.now();
      DateTime dueDate = DateTime.now().add(
        const Duration(days: 7),
      );
      bool saving = false;

      await showDialog(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              title: const Text('New Equipment Checkout'),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: selectedBorrower,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Borrower',
                          border: OutlineInputBorder(),
                        ),
                        items: borrowers.map((borrower) {
                          return DropdownMenuItem<int>(
                            value: borrower['borrower_id'] as int,
                            child: Text(
                              borrower['full_name'] as String,
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                          updateDialog(() {
                            selectedBorrower = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<int>(
                        initialValue: selectedEquipment,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Available Equipment',
                          border: OutlineInputBorder(),
                        ),
                        items: available.map((item) {
                          return DropdownMenuItem<int>(
                            value: item['equipment_id'] as int,
                            child: Text(
                              '${item['name']} (#${item['equipment_id']})',
                            ),
                          );
                        }).toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                          updateDialog(() {
                            selectedEquipment = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: const Text('Checkout Date'),
                        subtitle: Text(
                          DatabaseHelper.dateString(checkoutDate),
                        ),
                        onTap: saving
                            ? null
                            : () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: checkoutDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            updateDialog(() {
                              checkoutDate = picked;
                            });
                          }
                        },
                      ),

                      ListTile(
                        leading: const Icon(Icons.event),
                        title: const Text('Due Date'),
                        subtitle: Text(
                          DatabaseHelper.dateString(dueDate),
                        ),
                        onTap: saving
                            ? null
                            : () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: dueDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            updateDialog(() {
                              dueDate = picked;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm Checkout'),
                  onPressed: saving
                      ? null
                      : () async {
                    if (selectedBorrower == null ||
                        selectedEquipment == null) {
                      showMessage(
                        'Select a borrower and equipment item.',
                      );
                      return;
                    }

                    updateDialog(() => saving = true);

                    try {
                      await DatabaseHelper.createCheckout(
                        selectedEquipment!,
                        selectedBorrower!,
                        checkoutDate,
                        dueDate,
                      );

                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);

                      await loadCheckouts();
                      showMessage('Equipment checked out!');
                    } catch (error) {
                      showMessage(error.toString());
                      if (dialogContext.mounted) {
                        updateDialog(() => saving = false);
                      }
                    }
                  },
                ),
              ],
            );
          },
        ),
      );
    } catch (error) {
      showMessage(error.toString());
    }
  }

  Future<void> processReturn(
      Map<String, Object?> checkout,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Return Equipment?'),
        content: Text(
          'Mark ${checkout['equipment_name']} as returned?\n\n'
              'The transaction will remain in checkout history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Return'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.returnEquipment(
        checkout['checkout_id'] as int,
      );

      await loadCheckouts();
      showMessage('Equipment returned successfully!');
    } catch (error) {
      showMessage(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Active Checkouts',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: loadCheckouts,
                icon: const Icon(Icons.refresh),
              ),
              FilledButton.icon(
                onPressed: showCheckoutForm,
                icon: const Icon(Icons.add),
                label: const Text('New Checkout'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: loading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : checkouts.isEmpty
                ? const Center(
              child: Text(
                'No active checkouts.\n'
                    'Create a checkout to get started.',
                textAlign: TextAlign.center,
              ),
            )
                : ListView.builder(
              itemCount: checkouts.length,
              itemBuilder: (context, index) {
                final checkout = checkouts[index];
                final overdue =
                    checkout['status'] == 'Overdue';

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: ListTile(
                      leading: Icon(
                        overdue
                            ? Icons.warning_amber
                            : Icons.assignment_turned_in,
                        color: overdue
                            ? Colors.red
                            : Colors.indigo,
                      ),
                      title: Text(
                        checkout['equipment_name'] as String,
                      ),
                      subtitle: Text(
                        'Borrower: ${checkout['borrower_name']}\n'
                            'Checked out: ${checkout['checkout_date']}\n'
                            'Due: ${checkout['due_date']}\n'
                            'Status: ${checkout['status']}',
                      ),
                      isThreeLine: true,
                      trailing: FilledButton(
                        onPressed: () =>
                            processReturn(checkout),
                        child: const Text('Return'),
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
