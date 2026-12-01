import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';
import 'food_item.dart';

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

  // Increases the quantity of a selected food item.
  void addItem(FoodItem item) {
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

  // Calculates the total cost using cents.
  double calculateTotal(List<FoodItem> items) {
    int totalCents = 0;

    for (final item in items) {
      totalCents += (item.price * 100).round() * (quantities[item.id] ?? 0);
    }

    return totalCents / 100;
  }

  // Validates and sets the daily budget.
  void setBudget() {
    final value = double.tryParse(budgetController.text.trim());

    if (value == null || !value.isFinite || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid budget.')),
      );
      return;
    }

    setState(() {
      budget = (value * 100).round() / 100;
    });

    FocusScope.of(context).unfocus();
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
        final overBudget = total > budget;

        return Column(
          children: [
            // Daily budget input.
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: budgetController,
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
                    onPressed: setBudget,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFC72C),
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Set Budget'),
                  ),
                ],
              ),
            ),

            // Budget summary.
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                      overBudget ? Colors.red : Colors.green,
                    ),
                    if (overBudget && budget > 0)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Warning: You are over budget!',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Food items retrieved from SQLite.
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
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
                            onPressed: quantity > 0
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
                            onPressed: () => addItem(item),
                            icon: const Icon(
                              Icons.add_circle,
                              color: Color(0xFFDA291C),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Clears the current food selection.
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: quantities.isEmpty
                      ? null
                      : () {
                          setState(() {
                            quantities.clear();
                          });
                        },
                  child: const Text('Clear Selection'),
                ),
              ),
            ),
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
