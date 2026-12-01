class FoodItem {
  final int? id;
  final String name;
  final double price;

  const FoodItem({this.id, required this.name, required this.price});

  // Converts a food item into a database record.
  Map<String, dynamic> toMap() {
    return {if (id != null) 'id': id, 'name': name, 'price': price};
  }

  // Creates a food item from a database record.
  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      id: map['id'] as int,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
    );
  }
}
