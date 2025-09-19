import 'package:flutter/material.dart';
import 'package:mobile_assignment/Schedule.dart';
import 'invoice.dart';
import 'inventory.dart';
import 'Customer.dart';
import 'home_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'vehicle.dart'; // 添加 Vehicle 页面导入
import 'currency.dart';
import 'settings.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final CurrencyController _currencyController;
  late final SettingsController _settingsController;

  @override
  void initState() {
    super.initState();
    _currencyController = CurrencyController(initialCode: 'USD');
    _settingsController = SettingsController(datePattern: 'MM/dd/yyyy', timePattern: 'hh:mm a');
  }

  @override
  void dispose() {
    _currencyController.dispose();
    _settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      controller: _settingsController,
      child: CurrencyScope(
        controller: _currencyController,
        child: Builder(
          builder: (context) {
            final settings = SettingsScope.of(context);
            return AnimatedBuilder(
              animation: settings,
              builder: (context, _) {
                return MaterialApp(
                  title: 'Gearshift Management',
                  theme: ThemeData(
                    primaryColor: const Color(0xFF0D141C),
                    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
                    fontFamily: 'Inter',
                    textTheme: const TextTheme(
                      headlineMedium: TextStyle(
                        color: Color(0xFF0D141C),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.015,
                      ),
                      bodyMedium: TextStyle(
                        color: Color(0xFF0D141C),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      bodySmall: TextStyle(
                        color: Color(0xFF49739C),
                        fontSize: 14,
                        fontWeight: FontWeight.normal,
                      ),
                      labelSmall: TextStyle(
                        color: Color(0xFF49739C),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.015,
                      ),
                    ),
                  ),
                  darkTheme: ThemeData.dark().copyWith(
                    primaryColor: Colors.white,
                    scaffoldBackgroundColor: const Color(0xFF0D141C),
                    cardColor: const Color(0xFF1A1A1A),
                    textTheme: const TextTheme(
                      headlineMedium: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.015,
                      ),
                      bodyMedium: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      bodySmall: TextStyle(
                        color: Color(0xFFB0B0B0),
                        fontSize: 14,
                        fontWeight: FontWeight.normal,
                      ),
                      labelSmall: TextStyle(
                        color: Color(0xFFB0B0B0),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.015,
                      ),
                    ),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: const Color(0xFF2A2A2A),
                      hintStyle: const TextStyle(color: Color(0xFFB0B0B0)),
                      labelStyle: const TextStyle(color: Color(0xFFB0B0B0)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF404040)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF404040)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF3D98F4)),
                      ),
                    ),
                  ),
                  themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
                  home: const HomePage(), // Set HomePage as the default starting page
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// You can keep HomeScreen and other classes if needed, but they won't be the default
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0; // 改为默认选中 Vehicles 标签

  // List of screens for bottom navigation
  final List<Widget> _screens = [
    const VehiclePage(), // 第一个：Vehicle 页面
    const ScheduleScreen(),
    const CustomerPage(),
    InventoryScreen(),
    const InvoiceScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF0D141C),
        unselectedItemColor: const Color(0xFF49739C),
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        backgroundColor: const Color(0xFFF8FAFC),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car, size: 24), // 改为车辆图标
            label: 'Vehicles',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today, size: 24),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people, size: 24),
            label: 'CRM',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory, size: 24),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description, size: 24),
            label: 'Invoices',
          ),
        ],
        onTap: _onItemTapped,
      ),
    );
  }
}

// Placeholder widget for screens not yet implemented
class PlaceholderScreen extends StatelessWidget {
  final String title;

  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      body: Center(
        child: Text('$title Screen', style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}