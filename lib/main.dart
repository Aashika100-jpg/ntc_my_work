import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// Hide Firebase's internal AuthProvider to prevent name collisions
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

// --- Configuration ---
import 'firebase_options.dart';
import 'config/app_colors.dart';

// --- State Managers (Providers) ---
import 'providers/auth_provider.dart';
import 'providers/report_provider.dart';
import 'providers/map_filter_provider.dart';
import 'providers/diagnostic_provider.dart'; // Hardware telemetry provider

// --- Screens ---
import 'screens/login_screen.dart';
import 'screens/app_shell.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
        ChangeNotifierProvider(create: (_) => MapFilterProvider()),
        ChangeNotifierProvider(
          create: (_) => DiagnosticProvider(),
        ), // Added for the Radar Screen
      ],
      child: const NetworkOutageApp(),
    ),
  );
}

class NetworkOutageApp extends StatelessWidget {
  const NetworkOutageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NTC My Work',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        primaryColor: AppColors.cyan,
        useMaterial3: true,
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppColors.backgroundAlt,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

// Smart Router: Checks if user is logged in, and if they are an Admin
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return StreamBuilder<User?>(
      stream: authProvider.authStateStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.cyan),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          if (authProvider.isAdmin) {
            return const AdminDashboardScreen();
          } else {
            return const AppShell();
          }
        }

        return const LoginScreen();
      },
    );
  }
}
