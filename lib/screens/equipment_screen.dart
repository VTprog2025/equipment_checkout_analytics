
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class EquipmentScreen extends StatefulWidget {
  const EquipmentScreen({super.key});

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen> {
  List<Map<String, Object?>> equipment = [];
  String search = '';
  String categoryFilter = 'All';
  String availabilityFilter = 'All';
  bool loading = true;

  final categories = ['All', 'Laptop', 'Camera', 'Tablet', 'Other'];
  final conditions = ['Excellent', 'Good', 'Fair', 'Damaged'];

  @override
  void initState() {
    super.initState();
    loadEquipment();
  }

  Future<void> loadEquipment() async {
    try {
      final records = await DatabaseHelper.getEquipment();
      if (!mounted) return;
      setState(() {
        equipment = records;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(error.toString());
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Map<String, Object?>> get filteredEquipment {
    return equipment.where((item) {
      final name = (item['name'] as String).toLowerCase();

      return name.contains(search.toLowerCase()) &&
          (categoryFilter == 'All' ||
              item['category'] == categoryFilter) &&
          (availabilityFilter == 'All' ||
              item['availability'] == availabilityFilter);
    }).toList();
  }

  Future<void> showEquipmentForm([
    Map<String, Object?>? existing,
  ]) async {
    final nameController = TextEditingController(
      text: existing?['name'] as String? ?? '',
    );

    String category =
        existing?['category'] as String? ?? 'Laptop';
    String condition =
        existing?['condition'] as String? ?? 'Excellent';

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(existing == null ? 'Add Equipment' : 'Edit Equipment'),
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
                      labelText: 'Equipment Name',
                    ),
                    validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                    ),
                    items: categories.skip(1).map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        updateDialog(() => category = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: condition,
                    decoration: const InputDecoration(
                      labelText: 'Condition',
                    ),
                    items: conditions.map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        updateDialog(() => condition = value);
                      }
                    },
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
                    await DatabaseHelper.addEquipment(
                      nameController.text,
                      category,
                      condition,
                    );
                  } else {
                    await DatabaseHelper.updateEquipment(
                      existing['equipment_id'] as int,
                      nameController.text,
                      category,
                      condition,
                    );
                  }

                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await loadEquipment();
                } catch (error) {
                  if (mounted) showMessage(error.toString());
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
  }

  Future<void> deleteEquipment(int id) async {
    try {
      await DatabaseHelper.deleteEquipment(id);
      await loadEquipment();
      if (mounted) showMessage('Equipment deleted');
    } catch (error) {
      if (mounted) showMessage(error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredEquipment;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 250,
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search equipment',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() => search = value);
                  },
                ),
              ),
              DropdownButton<String>(
                value: categoryFilter,
                items: categories.map((value) {
                  return DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => categoryFilter = value);
                  }
                },
              ),
              DropdownButton<String>(
                value: availabilityFilter,
                items: ['All', 'Available', 'Checked Out']
                    .map((value) => DropdownMenuItem(
                  value: value,
                  child: Text(value),
                ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => availabilityFilter = value);
                  }
                },
              ),
              FilledButton.icon(
                onPressed: () => showEquipmentForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Equipment'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? const Center(
              child: Text('No matching equipment found.'),
            )
                : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.devices),
                    title: Text(item['name'] as String),
                    subtitle: Text(
                      '${item['category']} • '
                          '${item['condition']} • '
                          '${item['availability']}',
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Edit',
                          onPressed: () =>
                              showEquipmentForm(item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          tooltip: 'Delete',
                          onPressed: () => deleteEquipment(
                            item['equipment_id'] as int,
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
