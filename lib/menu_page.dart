import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'database_helper.dart';
import 'food_item.dart';
import 'order_plan.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  late Future<List<FoodItem>> foodItems;

  final TextEditingController budgetController = TextEditingController();

  final Map<int, int> quantities = {};

  double budget = 0;
  DateTime selectedDate = DateTime.now();
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    foodItems = DatabaseHelper.instance.getFoodItems();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  // Displays feedback to the user.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Formats dates for consistent database storage.
  String formatDate(DateTime date) {
    return date.toIso8601String().split('T').first;
  }

  // Opens the calendar for selecting an order date.
  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  // Adds an item only if it fits within the budget.
  void addItem(FoodItem item, List<FoodItem> items) {
    if (budget <= 0) {
      showMessage('Please set your daily budget first.');
      return;
    }

    final newTotalCents =
        (calculateTotal(items) * 100).round() + (item.price * 100).round();

    if (newTotalCents > (budget * 100).round()) {
      showMessage('Cannot add item: daily budget exceeded!');
      return;
    }

    setState(() {
      final id = item.id!;
      quantities[id] = (quantities[id] ?? 0) + 1;
    });
  }

  // Decreases the quantity of a selected food item.
  void removeItem(FoodItem item) {
    setState(() {
      final id = item.id!;
      final quantity = quantities[id] ?? 0;

      if (quantity > 1) {
        quantities[id] = quantity - 1;
      } else {
        quantities.remove(id);
      }
    });
  }

  // Calculates the total cost using integer cents.
  double calculateTotal(List<FoodItem> items) {
    int totalCents = 0;

    for (final item in items) {
      totalCents += (item.price * 100).round() * (quantities[item.id] ?? 0);
    }

    return totalCents / 100;
  }

  // Validates and sets the daily budget.
  void setBudget(List<FoodItem> items) {
    final value = double.tryParse(budgetController.text.trim());

    if (value == null || !value.isFinite || value < 0.01 || value > 1000000) {
      showMessage('Please enter a valid budget.');
      return;
    }

    final newBudget = (value * 100).round() / 100;

    if (newBudget < calculateTotal(items)) {
      showMessage('Budget cannot be lower than your selected items.');
      return;
    }

    setState(() {
      budget = newBudget;
    });

    FocusScope.of(context).unfocus();
  }

  // Saves the selected items and date to SQLite.
  Future<void> saveOrderPlan(List<FoodItem> items) async {
    if (isSaving) return;

    if (budget <= 0) {
      showMessage('Please set a daily budget.');
      return;
    }

    if (quantities.isEmpty) {
      showMessage('Please select at least one food item.');
      return;
    }

    final total = calculateTotal(items);

    if (total > budget) {
      showMessage('Cannot save an order over budget.');
      return;
    }

    final selectedItems = items
        .where((item) => (quantities[item.id] ?? 0) > 0)
        .map(
          (item) => {
            'foodId': item.id,
            'name': item.name,
            'price': item.price,
            'quantity': quantities[item.id],
          },
        )
        .toList();

    final plan = OrderPlan(
      date: formatDate(selectedDate),
      budget: budget,
      totalCost: total,
      items: jsonEncode(selectedItems),
    );

    setState(() {
      isSaving = true;
    });

    try {
      await DatabaseHelper.instance.insertOrderPlan(plan);

      if (!mounted) return;

      setState(() {
        quantities.clear();
      });

      showMessage('Order plan saved successfully!');
    } catch (error) {
      if (mounted) {
        showMessage('Unable to save order plan: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FoodItem>>(
      future: foodItems,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final items = snapshot.data ?? [];
        final total = calculateTotal(items);
        final remaining = budget - total;

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // Daily budget input.
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: budgetController,
                    enabled: !isSaving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Daily Budget',
                      prefixText: '\$ ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: isSaving ? null : () => setBudget(items),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC72C),
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Set Budget'),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Date selection.
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.calendar_month,
                  color: Color(0xFFDA291C),
                ),
                title: const Text('Order Date'),
                subtitle: Text(formatDate(selectedDate)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: isSaving ? null : pickDate,
              ),
            ),

            // Budget summary.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    buildSummaryRow('Daily Budget', budget, Colors.black),
                    buildSummaryRow('Total Cost', total, Colors.black),
                    const Divider(),
                    buildSummaryRow(
                      'Remaining Budget',
                      remaining,
                      Colors.green,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Save and clear buttons.
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: quantities.isEmpty || isSaving
                        ? null
                        : () {
                            setState(() {
                              quantities.clear();
                            });
                          },
                    child: const Text('Clear Selection'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : () => saveOrderPlan(items),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDA291C),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.save),
                    label: Text(isSaving ? 'Saving...' : 'Save Order'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Text(
              'Select Food Items',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            // Food items retrieved from SQLite.
            ...items.map((item) {
              final quantity = quantities[item.id] ?? 0;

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
                        onPressed: quantity > 0 && !isSaving
                            ? () => removeItem(item)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$quantity',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: isSaving ? null : () => addItem(item, items),
                        icon: const Icon(
                          Icons.add_circle,
                          color: Color(0xFFDA291C),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // Reusable widget for displaying budget information.
  Widget buildSummaryRow(String label, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
