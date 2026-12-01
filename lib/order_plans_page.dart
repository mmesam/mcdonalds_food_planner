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
