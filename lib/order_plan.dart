class OrderPlan {
  final int? id;
  final String date;
  final double budget;
  final double totalCost;
  final String items;

  const OrderPlan({
    this.id,
    required this.date,
    required this.budget,
    required this.totalCost,
    required this.items,
  });

  // Converts an order plan into a database record.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'budget': budget,
      'totalCost': totalCost,
      'items': items,
    };
  }

  // Creates an order plan from a database record.
  factory OrderPlan.fromMap(Map<String, dynamic> map) {
    return OrderPlan(
      id: map['id'] as int?,
      date: map['date'] as String,
      budget: (map['budget'] as num).toDouble(),
      totalCost: (map['totalCost'] as num).toDouble(),
      items: map['items'] as String,
    );
  }
}
