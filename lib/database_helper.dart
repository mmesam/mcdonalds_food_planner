import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'food_item.dart';
import 'order_plan.dart';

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

    return await openDatabase(
      path,
      version: 2,
      onCreate: createDatabase,
      onUpgrade: upgradeDatabase,
    );
  }

  // Creates the database tables and seeds the menu.
  Future<void> createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL CHECK(price >= 0)
      )
    ''');

    await createOrderPlansTable(db);
    await seedFoodItems(db);
  }

  // Upgrades existing databases without deleting menu data.
  Future<void> upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await createOrderPlansTable(db);
    }
  }

  // Creates the table for saved daily order plans.
  Future<void> createOrderPlansTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS order_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        budget REAL NOT NULL CHECK(budget >= 0),
        totalCost REAL NOT NULL CHECK(totalCost >= 0),
        items TEXT NOT NULL
      )
    ''');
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

  // Saves a new daily order plan.
  Future<int> insertOrderPlan(OrderPlan plan) async {
    final db = await database;

    return await db.insert('order_plans', plan.toMap());
  }

  // Retrieves all saved order plans.
  Future<List<OrderPlan>> getOrderPlans() async {
    final db = await database;

    final results = await db.query(
      'order_plans',
      orderBy: 'date DESC, id DESC',
    );

    return results.map(OrderPlan.fromMap).toList();
  }

  // Retrieves order plans for a specific date.
  Future<List<OrderPlan>> getOrderPlansByDate(String date) async {
    final db = await database;

    final results = await db.query(
      'order_plans',
      where: 'date = ?',
      whereArgs: [date],
    );

    return results.map(OrderPlan.fromMap).toList();
  }

  // Adds a new food item to the database.
  Future<int> insertFoodItem(FoodItem item) async {
    final db = await database;

    return await db.insert('food_items', item.toMap());
  }

  // Updates an existing food item using its ID.
  Future<int> updateFoodItem(FoodItem item) async {
    final db = await database;

    return await db.update(
      'food_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  // Deletes a specific food item from the database.
  Future<int> deleteFoodItem(int id) async {
    final db = await database;

    return await db.delete('food_items', where: 'id = ?', whereArgs: [id]);
  }

  // Updates an existing order plan using its ID.
  Future<int> updateOrderPlan(OrderPlan plan) async {
    final db = await database;

    return await db.update(
      'order_plans',
      plan.toMap(),
      where: 'id = ?',
      whereArgs: [plan.id],
    );
  }

  // Deletes a specific saved order plan.
  Future<int> deleteOrderPlan(int id) async {
    final db = await database;

    return await db.delete('order_plans', where: 'id = ?', whereArgs: [id]);
  }
}
