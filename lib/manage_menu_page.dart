import 'package:material_ui/material_ui.dart';

import 'database_helper.dart';
import 'food_item.dart';

class ManageMenuPage extends StatefulWidget {
  const ManageMenuPage({super.key});

  @override
  State<ManageMenuPage> createState() => _ManageMenuPageState();
}

class _ManageMenuPageState extends State<ManageMenuPage> {
  late Future<List<FoodItem>> foodItems;

  @override
  void initState() {
    super.initState();
    foodItems = DatabaseHelper.instance.getFoodItems();
  }

  // Refreshes the menu after database changes.
  void refreshMenu() {
    setState(() {
      foodItems = DatabaseHelper.instance.getFoodItems();
    });
  }

  // Displays feedback to the user.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Opens a dialog for adding or updating a food item.
  Future<void> showFoodDialog({FoodItem? item}) async {
    final nameController = TextEditingController(text: item?.name ?? '');

    final priceController = TextEditingController(
      text: item?.price.toStringAsFixed(2) ?? '',
    );

    final formKey = GlobalKey<FormState>();
    final isEditing = item != null;

    final result = await showDialog<FoodItem>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Update Food Item' : 'Add Food Item'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Food Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a food name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Price',
                      prefixText: '\$ ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final price = double.tryParse(value?.trim() ?? '');

                      if (price == null ||
                          !price.isFinite ||
                          price < 0 ||
                          price > 1000000) {
                        return 'Enter a valid price';
                      }

                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDA291C),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                final price = double.parse(priceController.text.trim());

                final food = FoodItem(
                  id: item?.id,
                  name: nameController.text.trim(),
                  price: (price * 100).round() / 100,
                );

                Navigator.pop(dialogContext, food);
              },
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        );
      },
    );

    // Dispose controllers after the dialog closes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      priceController.dispose();
    });

    if (result == null || !mounted) return;

    try {
      if (isEditing) {
        await DatabaseHelper.instance.updateFoodItem(result);
      } else {
        await DatabaseHelper.instance.insertFoodItem(result);
      }

      if (!mounted) return;

      refreshMenu();

      showMessage(
        isEditing
            ? 'Food item updated successfully!'
            : 'Food item added successfully!',
      );
    } catch (error) {
      if (mounted) {
        showMessage('Unable to save food item: $error');
      }
    }
  }

  // Confirms and deletes a specific food item.
  Future<void> deleteFood(FoodItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Food Item'),
          content: Text('Are you sure you want to delete ${item.name}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDA291C),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.instance.deleteFoodItem(item.id!);

      if (!mounted) return;

      refreshMenu();
      showMessage('Food item deleted successfully!');
    } catch (error) {
      if (mounted) {
        showMessage('Unable to delete food item: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manage Food Items',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDA291C),
                ),
              ),
              const SizedBox(height: 8),
              const Text('Add, update or delete restaurant menu items.'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => showFoodDialog(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC72C),
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Food Item'),
                ),
              ),
            ],
          ),
        ),

        // Displays food items retrieved from SQLite.
        Expanded(
          child: FutureBuilder<List<FoodItem>>(
            future: foodItems,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final items = snapshot.data ?? [];

              if (items.isEmpty) {
                return const Center(child: Text('No food items available.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFC72C),
                        child: Icon(Icons.fastfood, color: Color(0xFFDA291C)),
                      ),
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('\$${item.price.toStringAsFixed(2)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Update food item',
                            onPressed: () {
                              showFoodDialog(item: item);
                            },
                            icon: const Icon(Icons.edit, color: Colors.blue),
                          ),
                          IconButton(
                            tooltip: 'Delete food item',
                            onPressed: () => deleteFood(item),
                            icon: const Icon(
                              Icons.delete,
                              color: Color(0xFFDA291C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
