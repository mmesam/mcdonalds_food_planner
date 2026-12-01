
import 'package:flutter_test/flutter_test.dart';
import 'package:mcdonalds_food_planner/main.dart';

void main() {
  testWidgets('Home screen displays restaurant branding',
          (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        expect(find.text("McDonald's"), findsOneWidget);
        expect(find.text('Food Planner'), findsOneWidget);
        expect(find.text('Browse Menu'), findsOneWidget);
      });

  testWidgets('Browse Menu opens menu page',
          (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        await tester.tap(find.text('Browse Menu'));
        await tester.pumpAndSettle();

        expect(find.text('Menu - Coming Soon'), findsOneWidget);
      });
}
