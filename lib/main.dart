import 'package:material_ui/material_ui.dart';

import 'menu_page.dart';
import 'order_plans_page.dart';
import 'manage_menu_page.dart';

void main() {
  runApp(const MyApp());
}

// Root application and restaurant theme.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color mcdRed = Color(0xFFDA291C);
  static const Color mcdYellow = Color(0xFFFFC72C);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "McDonald's Food Planner",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: mcdRed,
          primary: mcdRed,
          secondary: mcdYellow,
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF8E7),
        appBarTheme: const AppBarTheme(
          backgroundColor: mcdRed,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

// Main screen with navigation for the application.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;

  final List<String> pageTitles = [
    'Home',
    'Menu',
    'Order Plans',
    'Manage Menu',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pageTitles[selectedIndex])),
      body: selectedIndex == 0
          ? buildHomePage()
          : selectedIndex == 1
          ? const MenuPage()
          : selectedIndex == 2
          ? const OrderPlansPage()
          : const ManageMenuPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: MyApp.mcdYellow,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Order Plans',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Manage Menu',
          ),
        ],
      ),
    );
  }

  // Displays the restaurant branding and welcome message.
  Widget buildHomePage() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: MyApp.mcdRed,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Center(
                child: Text(
                  'M',
                  style: TextStyle(
                    fontSize: 100,
                    fontWeight: FontWeight.bold,
                    color: MyApp.mcdYellow,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "McDonald's",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: MyApp.mcdRed,
              ),
            ),
            const Text(
              'Food Planner',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Plan your meals, manage your budget, '
              'and save your daily orders.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyApp.mcdYellow,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
              onPressed: () {
                setState(() {
                  selectedIndex = 1;
                });
              },
              icon: const Icon(Icons.restaurant_menu),
              label: const Text('Browse Menu'),
            ),
          ],
        ),
      ),
    );
  }
}
