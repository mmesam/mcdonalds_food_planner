import 'food_item.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'database_helper.dart';
import 'order_plan.dart';

class OrderPlansPage extends StatefulWidget {
  const OrderPlansPage({super.key});

  @override
  State<OrderPlansPage> createState() => _OrderPlansPageState();
}

class _OrderPlansPageState extends State<OrderPlansPage> {
  late Future<List<OrderPlan>> orderPlans;

  DateTime? filterDate;

  @override
  void initState() {
    super.initState();
    loadOrderPlans();
  }

  // Formats dates for database queries.
  String formatDate(DateTime date) {
    return date.toIso8601String().split('T').first;
  }

  // Retrieves all orders or orders for a selected date.
  void loadOrderPlans() {
    if (filterDate == null) {
      orderPlans = DatabaseHelper.instance.getOrderPlans();
    } else {
      orderPlans = DatabaseHelper.instance.getOrderPlansByDate(
        formatDate(filterDate!),
      );
    }
  }

  // Opens a calendar to search for orders by date.
  Future<void> searchByDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: filterDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        filterDate = picked;
        loadOrderPlans();
      });
    }
  }

  // Removes the date filter and displays all orders.
  void showAllOrders() {
    setState(() {
      filterDate = null;
      loadOrderPlans();
    });
  }

  // Refreshes saved orders from SQLite.
  Future<void> refreshOrders() async {
    setState(() {
      loadOrderPlans();
    });

    await orderPlans;
  }

  // Displays feedback to the user.
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Opens a dialog to update an existing order plan.
  Future<void> editOrderPlan(OrderPlan plan) async {
    List<FoodItem> menuItems;

    try {
      menuItems = await DatabaseHelper.instance.getFoodItems();
    } catch (error) {
      if (mounted) {
        showMessage('Unable to load menu: $error');
      }
      return;
    }

    if (!mounted) return;

    DateTime selectedDate = DateTime.parse(plan.date);

    String budgetInput = plan.budget.toStringAsFixed(2);

    final savedItems = jsonDecode(plan.items) as List<dynamic>;

    final Map<int, Map<String, dynamic>> editableItems = {
      for (final item in menuItems)
        item.id!: {
          'foodId': item.id,
          'name': item.name,
          'price': item.price,
          'quantity': 0,
        },
    };

    // Preserves previously saved food names and prices.
    for (final item in savedItems) {
      editableItems[item['foodId'] as int] = Map<String, dynamic>.from(
        item as Map,
      );
    }

    String? errorMessage;

    final updatedPlan = await showDialog<OrderPlan>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            int totalCents = 0;

            for (final item in editableItems.values) {
              final price = (item['price'] as num).toDouble();
              final quantity = item['quantity'] as int;

              totalCents += (price * 100).round() * quantity;
            }

            final total = totalCents / 100;
            final budget = double.tryParse(budgetInput) ?? 0;

            return AlertDialog(
              title: Text('Update Order #${plan.id}'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        initialValue: budgetInput,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Daily Budget',
                          prefixText: '\$ ',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setDialogState(() {
                            budgetInput = value;
                            errorMessage = null;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month),
                        title: const Text('Order Date'),
                        subtitle: Text(formatDate(selectedDate)),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );

                          if (picked != null && dialogContext.mounted) {
                            setDialogState(() {
                              selectedDate = picked;
                            });
                          }
                        },
                      ),

                      const Divider(),

                      buildSummaryRow('Total Cost', total, Colors.black),

                      buildSummaryRow(
                        'Remaining',
                        budget - total,
                        total > budget ? Colors.red : Colors.green,
                      ),

                      const Divider(),

                      const Text(
                        'Food Items',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      ...editableItems.values.map((item) {
                        final quantity = item['quantity'] as int;
                        final price = (item['price'] as num).toDouble();

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item['name'] as String),
                          subtitle: Text('\$${price.toStringAsFixed(2)}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: quantity > 0
                                    ? () {
                                        setDialogState(() {
                                          item['quantity'] = quantity - 1;
                                          errorMessage = null;
                                        });
                                      }
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('$quantity'),
                              IconButton(
                                onPressed: () {
                                  setDialogState(() {
                                    if (!budget.isFinite ||
                                        budget < 0.01 ||
                                        budget > 1000000) {
                                      errorMessage = 'Enter a valid budget.';
                                      return;
                                    }

                                    if (totalCents + (price * 100).round() >
                                        (budget * 100).round()) {
                                      errorMessage = 'Daily budget exceeded!';
                                      return;
                                    }

                                    item['quantity'] = quantity + 1;
                                    errorMessage = null;
                                  });
                                },
                                icon: const Icon(
                                  Icons.add_circle,
                                  color: Color(0xFFDA291C),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              actions: [
                if (errorMessage != null)
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),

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
                    final enteredBudget = double.tryParse(budgetInput.trim());

                    if (enteredBudget == null ||
                        !enteredBudget.isFinite ||
                        enteredBudget < 0.01 ||
                        enteredBudget > 1000000) {
                      setDialogState(() {
                        errorMessage = 'Enter a valid budget.';
                      });
                      return;
                    }

                    final budgetCents = (enteredBudget * 100).round();

                    final selectedItems = editableItems.values
                        .where((item) => (item['quantity'] as int) > 0)
                        .toList();

                    if (selectedItems.isEmpty) {
                      setDialogState(() {
                        errorMessage = 'Select at least one food item.';
                      });
                      return;
                    }

                    if (totalCents > budgetCents) {
                      setDialogState(() {
                        errorMessage = 'Total cost exceeds the budget.';
                      });
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      OrderPlan(
                        id: plan.id,
                        date: formatDate(selectedDate),
                        budget: budgetCents / 100,
                        totalCost: total,
                        items: jsonEncode(selectedItems),
                      ),
                    );
                  },
                  child: const Text('Update Order'),
                ),
              ],
            );
          },
        );
      },
    );

    if (updatedPlan == null || !mounted) return;

    try {
      final affectedRows = await DatabaseHelper.instance.updateOrderPlan(
        updatedPlan,
      );

      if (!mounted) return;

      if (affectedRows == 0) {
        showMessage('Order plan no longer exists.');
        return;
      }

      showAllOrders();
      showMessage('Order plan updated successfully!');
    } catch (error) {
      if (mounted) {
        showMessage('Unable to update order: $error');
      }
    }
  }

  // Confirms and deletes an existing order plan.
  Future<void> deleteOrderPlan(OrderPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Order Plan'),
          content: Text('Are you sure you want to delete Order #${plan.id}?'),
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
      final affectedRows = await DatabaseHelper.instance.deleteOrderPlan(
        plan.id!,
      );

      if (!mounted) return;

      setState(() {
        loadOrderPlans();
      });

      showMessage(
        affectedRows > 0
            ? 'Order plan deleted successfully!'
            : 'Order plan no longer exists.',
      );
    } catch (error) {
      if (mounted) {
        showMessage('Unable to delete order: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search and filter controls.
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saved Order Plans',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDA291C),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: searchByDate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC72C),
                        foregroundColor: Colors.black,
                      ),
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Search by Date'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: showAllOrders,
                    child: const Text('Show All'),
                  ),
                  IconButton(
                    onPressed: refreshOrders,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh orders',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                filterDate == null
                    ? 'Showing all saved orders'
                    : 'Showing orders for ${formatDate(filterDate!)}',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),

        // Displays saved order plans from SQLite.
        Expanded(
          child: FutureBuilder<List<OrderPlan>>(
            future: orderPlans,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final plans = snapshot.data ?? [];

              if (plans.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.receipt_long,
                        size: 80,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No order plans found',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        filterDate == null
                            ? 'Create an order from the Menu tab.'
                            : 'No saved orders for this date.',
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: refreshOrders,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: plans.length,
                  itemBuilder: (context, index) {
                    return buildOrderCard(plans[index]);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Displays the details of a saved order.
  Widget buildOrderCard(OrderPlan plan) {
    final items = jsonDecode(plan.items) as List<dynamic>;
    final remaining = plan.budget - plan.totalCost;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFC72C),
          child: Icon(Icons.receipt_long, color: Color(0xFFDA291C)),
        ),
        title: Text(
          'Order #${plan.id}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(plan.date),
        trailing: Text(
          '\$${plan.totalCost.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFFDA291C),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildSummaryRow('Daily Budget', plan.budget, Colors.black),
                buildSummaryRow('Total Cost', plan.totalCost, Colors.black),
                buildSummaryRow('Remaining Budget', remaining, Colors.green),
                const Divider(),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => editOrderPlan(plan),
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => deleteOrderPlan(plan),
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDA291C),
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                const Text(
                  'Selected Food Items',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                // Displays each saved food item and quantity.
                ...items.map((item) {
                  final name = item['name'] as String;
                  final quantity = item['quantity'] as int;
                  final price = (item['price'] as num).toDouble();
                  final subtotal = price * quantity;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.fastfood,
                      color: Color(0xFFDA291C),
                    ),
                    title: Text(name),
                    subtitle: Text('$quantity x \$${price.toStringAsFixed(2)}'),
                    trailing: Text(
                      '\$${subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Reusable widget for displaying financial information.
  Widget buildSummaryRow(String label, double amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}
