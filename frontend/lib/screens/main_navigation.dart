import 'package:flutter/material.dart';
import '../core/matte_theme.dart';
import 'home_screen.dart';
import 'hub_screen.dart';
import 'notepad_screen.dart';
import 'premium_profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const HubScreen(),
    const NotepadScreen(roomId: "global_hub"),
    const Center(child: Text("Messages", style: TextStyle(color: Colors.white))), // Placeholder for DMs
    const PremiumProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbifonMatteTheme.backgroundDark,
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: OrbifonMatteTheme.borderDark, width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: OrbifonMatteTheme.backgroundDark,
          selectedItemColor: OrbifonMatteTheme.textPrimary,
          unselectedItemColor: OrbifonMatteTheme.textSecondary,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: "Home"),
            BottomNavigationBarItem(icon: Icon(Icons.search), activeIcon: Icon(Icons.search_sharp), label: "Search"),
            BottomNavigationBarItem(icon: Icon(Icons.edit_note_outlined), activeIcon: Icon(Icons.edit_note), label: "Notepad"),
            BottomNavigationBarItem(icon: Icon(Icons.mail_outline), activeIcon: Icon(Icons.mail), label: "DMs"),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: "Profile"),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {},
              backgroundColor: OrbifonMatteTheme.accentPurple,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}
