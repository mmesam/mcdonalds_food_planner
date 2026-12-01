import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'food_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();

  DatabaseHelper._();

  static Database? _database;

  // Opens the existing database or creates a new one.
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await initializeDatabase();
    return _database!;
  }

  Future<Database> initializeDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'mcdonalds.db');

    return await openDatabase(path, version: 1, onCreate: createDatabase);
  }

  // Creates the food table and seeds the initial menu.
  Future<void> createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL CHECK(price >= 0)
      )
    ''');

    await seedFoodItems(db);
  }

  // Inserts the default McDonald's menu items.
  Future<void> seedFoodItems(Database db) async {
    const items = [
      FoodItem(name: 'Big Mac', price: 6.49),
      FoodItem(name: 'McChicken', price: 5.49),
      FoodItem(name: 'Quarter Pounder', price: 6.99),
      FoodItem(name: 'Double Quarter Pounder', price: 8.99),
      FoodItem(name: 'Cheeseburger', price: 2.99),
      FoodItem(name: 'Double Cheeseburger', price: 3.99),
      FoodItem(name: 'Hamburger', price: 2.49),
      FoodItem(name: 'McDouble', price: 3.49),
      FoodItem(name: 'Junior Chicken', price: 3.29),
      FoodItem(name: 'Filet-O-Fish', price: 5.99),
      FoodItem(name: '6 Chicken McNuggets', price: 5.49),
      FoodItem(name: '10 Chicken McNuggets', price: 7.49),
      FoodItem(name: 'Small Fries', price: 2.49),
      FoodItem(name: 'Medium Fries', price: 3.49),
      FoodItem(name: 'Large Fries', price: 4.49),
      FoodItem(name: 'Egg McMuffin', price: 4.49),
      FoodItem(name: 'Sausage McMuffin', price: 3.99),
      FoodItem(name: 'Hash Brown', price: 1.99),
      FoodItem(name: 'Hotcakes', price: 4.99),
      FoodItem(name: 'Apple Pie', price: 1.99),
      FoodItem(name: 'Oreo McFlurry', price: 4.29),
      FoodItem(name: 'Vanilla Cone', price: 1.99),
      FoodItem(name: 'Coca-Cola', price: 2.29),
      FoodItem(name: 'Iced Coffee', price: 2.99),
      FoodItem(name: 'Orange Juice', price: 2.49),
    ];

    final batch = db.batch();

    for (final item in items) {
      batch.insert('food_items', item.toMap());
    }

    await batch.commit(noResult: true);
  }

  // Retrieves all food items in alphabetical order.
  Future<List<FoodItem>> getFoodItems() async {
    final db = await database;

    final results = await db.query('food_items', orderBy: 'name ASC');

    return results.map(FoodItem.fromMap).toList();
  }
}
