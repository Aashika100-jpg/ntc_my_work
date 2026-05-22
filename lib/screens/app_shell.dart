import 'package:flutter/material.dart';

import '../config/app_colors.dart';

// Import all 4 screens
import 'home_diagnostic_screen.dart';
import 'map_screen.dart'; 
import 'report_submission_screen.dart';
import 'user_profile_screen.dart'; // We will create this below!

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  // The 4 main screens of the app
  final List<Widget> _screens = [
    const HomeDiagnosticScreen(), 
    const MapScreen(),
    const ReportSubmissionScreen(),
    const UserProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        // CRITICAL FIX: 'fixed' prevents the black screen/invisible icon bug when you have 4+ tabs
        type: BottomNavigationBarType.fixed, 
        backgroundColor: AppColors.backgroundAlt,
        selectedItemColor: AppColors.cyan,
        unselectedItemColor: AppColors.mutedText,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.radar_rounded), label: 'Radar'),
          BottomNavigationBarItem(icon: Icon(Icons.map_rounded), label: 'Map'),
          BottomNavigationBarItem(icon: Icon(Icons.report_problem_rounded), label: 'Report'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}