
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class BorrowersScreen extends StatefulWidget {
  const BorrowersScreen({super.key});

  @override
  State<BorrowersScreen> createState() => _BorrowersScreenState();
}

class _BorrowersScreenState extends State<BorrowersScreen> {
  List<Map<String, Object?>> borrowers = [];
  String search = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadBorrowers();
  }

  Future<void> loadBorrowers() async {
    try {
      final results = await DatabaseHelper.getBorrowers();
      if (!mounted) return;
      setState(() {
        borrowers = results;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(error.toString());
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Map<String, Object?>> get filteredBorrowers {
    return borrowers.where((borrower) {
      final name =
      (borrower['full_name'] as String).toLowerCase();
      final department =
      (borrower['department'] as String).toLowerCase();
      final query = search.toLowerCase();

      return name.contains(query) || department.contains(query);
    }).toList();
  }

  Future<void> showBorrowerForm([
    Map<String, Object?>? existing,
  ]) async {
    final nameController = TextEditingController(
      text: existing?['full_name'] as String? ?? '',
    );
    final emailController = TextEditingController(
      text: existing?['email'] as String? ?? '',
    );
    final departmentController = TextEditingController(
      text: existing?['department'] as String? ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          existing == null ? 'Register Borrower' : 'Edit Borrower',
        ),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }

                    final emailPattern =
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                    if (!emailPattern.hasMatch(value.trim())) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: departmentController,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Department is required'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              try {
                if (existing == null) {
                  await DatabaseHelper.addBorrower(
                    nameController.text,
                    emailController.text,
                    departmentController.text,
                  );
                } else {
                  await DatabaseHelper.updateBorrower(
                    existing['borrower_id'] as int,
                    nameController.text,
                    emailController.text,
                    departmentController.text,
                  );
                }

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                await loadBorrowers();
                showMessage('Borrower saved successfully');
              } catch (error) {
                showMessage(error.toString());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    nameController.dispose();
    emailController.dispose();
    departmentController.dispose();
  }

  Future<void> deleteBorrower(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Borrower?'),
        content: const Text(
          'Borrowers with checkout history cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.deleteBorrower(id);
      await loadBorrowers();
      showMessage('Borrower deleted');
    } catch (error) {
      showMessage(error.toString());
    }
  }

  Future<void> showBorrowerDetails(
      Map<String, Object?> borrower,
      ) async {
    try {
      final history = await DatabaseHelper.getHistory(
        borrowerId: borrower['borrower_id'] as int,
      );

      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(borrower['full_name'] as String),
          content: SizedBox(
            width: 450,
            height: 350,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Email: ${borrower['email']}'),
                Text('Department: ${borrower['department']}'),
                const SizedBox(height: 12),
                Text(
                  'Active equipment: ${borrower['active_count']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(),
                const Text(
                  'Checkout Transactions',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: history.isEmpty
                      ? const Center(
                    child: Text('No checkout history'),
                  )
                      : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final record = history[index];
                      return ListTile(
                        leading: const Icon(Icons.devices),
                        title: Text(
                          record['equipment_name'] as String,
                        ),
                        subtitle: Text(
                          'Due: ${record['due_date']}\n'
                              'Status: ${record['status']}',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      showMessage(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredBorrowers;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search borrowers',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() => search = value);
                  },
                ),
              ),
              FilledButton.icon(
                onPressed: () => showBorrowerForm(),
                icon: const Icon(Icons.person_add),
                label: const Text('Register Borrower'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? const Center(
              child: Text('No matching borrowers found.'),
            )
                : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final borrower = items[index];

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person),
                    ),
                    title: Text(
                      borrower['full_name'] as String,
                    ),
                    subtitle: Text(
                      '${borrower['department']}\n'
                          'Active checkouts: ${borrower['active_count']}',
                    ),
                    isThreeLine: true,
                    onTap: () => showBorrowerDetails(borrower),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        IconButton(
                          tooltip: 'View details',
                          icon: const Icon(Icons.visibility),
                          onPressed: () =>
                              showBorrowerDetails(borrower),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit),
                          onPressed: () =>
                              showBorrowerForm(borrower),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete),
                          onPressed: () => deleteBorrower(
                            borrower['borrower_id'] as int,
                          ),
                        ),
                      ],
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
