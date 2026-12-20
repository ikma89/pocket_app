import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'expenses_screen.dart';
import 'savings_screen.dart';
import 'calendar_screen.dart';
import 'package:provider/provider.dart';
import '../services/settings_provider.dart';
import '../utils/strings.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final PageController _pageController = PageController(initialPage: 0);
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: PageView(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          children: [
            HomeScreen(onTabChange: _onTabTapped),
            const ExpensesScreen(),
            const SavingsScreen(),
            const CalendarScreen(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.home),
              label: S.tr(context.watch<SettingsProvider>().isArabic, 'home')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.receipt),
              label:
                  S.tr(context.watch<SettingsProvider>().isArabic, 'expenses')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.savings),
              label:
                  S.tr(context.watch<SettingsProvider>().isArabic, 'savings')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.calendar_month),
              label:
                  S.tr(context.watch<SettingsProvider>().isArabic, 'calendar')),
        ],
      ),
    );
  }
}
