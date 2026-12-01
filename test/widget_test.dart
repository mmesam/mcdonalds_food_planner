import 'package:flutter_test/flutter_test.dart';
import 'package:mcdonalds_food_planner/main.dart';
import 'package:mcdonalds_food_planner/food_item.dart';

void main() {
  testWidgets('Home screen displays restaurant branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text("McDonald's"), findsOneWidget);
    expect(find.text('Food Planner'), findsOneWidget);
    expect(find.text('Browse Menu'), findsOneWidget);
  });

  test('Food item converts to database record', () {
    const item = FoodItem(id: 1, name: 'Big Mac', price: 6.49);

    final map = item.toMap();

    expect(map['id'], 1);
    expect(map['name'], 'Big Mac');
    expect(map['price'], 6.49);
  });

  test('Food item loads from database record', () {
    final item = FoodItem.fromMap({'id': 1, 'name': 'Big Mac', 'price': 6.49});

    expect(item.id, 1);
    expect(item.name, 'Big Mac');
    expect(item.price, 6.49);
  });
}
