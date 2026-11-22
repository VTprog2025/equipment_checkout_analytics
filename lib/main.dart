
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database/database_helper.dart';
import 'screens/equipment_screen.dart';
import 'screens/borrowers_screen.dart';
import 'screens/checkouts_screen.dart';
import 'screens/history_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configure SQLite for Chrome.
  databaseFactory = databaseFactoryFfiWeb;

  // Open our equipment database before starting the application.
  await DatabaseHelper.database;

  runApp(const EquipmentCheckoutApp());
}

// Main application configuration.
class EquipmentCheckoutApp extends StatelessWidget {
  const EquipmentCheckoutApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'University Equipment Checkout',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// Main navigation screen containing our four sections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  // Changes when switching sections so each screen
  // retrieves fresh information from SQLite.
  int refreshVersion = 0;

  final List<String> titles = [
    'Equipment',
    'Borrowers',
    'Checkouts',
    'History',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[selectedIndex]),
        backgroundColor:
        Theme.of(context).colorScheme.primaryContainer,
      ),

      // Display the selected section.
      body: IndexedStack(
        index: selectedIndex,
        children: [
          EquipmentScreen(
            key: ValueKey('equipment-$refreshVersion'),
          ),
          BorrowersScreen(
            key: ValueKey('borrowers-$refreshVersion'),
          ),
          CheckoutsScreen(
            key: ValueKey('checkouts-$refreshVersion'),
          ),
          HistoryScreen(
            key: ValueKey('history-$refreshVersion'),
          ),
        ],
      ),

      // Navigation between the four application sections.
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
            refreshVersion++;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.devices),
            label: 'Equipment',
          ),
          NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Borrowers',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment),
            label: 'Checkouts',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
