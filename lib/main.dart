import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
// Konfigurasi Firebase yang di-generate otomatis oleh Flutterfire
import 'firebase_options.dart';

// --- IMPORT PROVIDER ---
import 'features/patients/pet_provider.dart';
import 'features/inventory/inventory_provider.dart';
import 'features/dashboard/dashboard_provider.dart';
import 'features/reminders/reminder_provider.dart';
import 'features/auth/auth_provider.dart';
import 'features/management/menu_permission_provider.dart';
import 'features/management/user_management_provider.dart';

// --- IMPORT SCREEN ---
import 'features/dashboard/main_navigation_screen.dart';
import 'features/auth/login_screen.dart';
import 'core/theme.dart';
import 'features/pos/pos_provider.dart';

void main() async {
  // Wajib dipanggil sebelum inisialisasi hal-hal yang bersifat asinkron (seperti Firebase)
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase dengan opsi default sesuai platform (Web/Android/iOS)
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Preload font agar tidak delay saat pertama render UI
  await GoogleFonts.pendingFonts([GoogleFonts.poppins()]);

  final reminderProvider = ReminderProvider();
  await reminderProvider.initialize();

  final authProvider = AuthProvider();
  await authProvider.initialize();

  final menuPermissionProvider = MenuPermissionProvider();
  final userManagementProvider = UserManagementProvider();

  runApp(
    // MultiProvider membungkus aplikasi agar semua data state bisa dibagikan secara global
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: menuPermissionProvider),
        ChangeNotifierProvider.value(value: userManagementProvider),
        ChangeNotifierProvider(create: (_) => PetProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => PosProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider.value(value: reminderProvider),
      ],
      child: const PawPawApp(),
    ),
  );
}

class PawPawApp extends StatelessWidget {
  const PawPawApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PawPaw Vetcare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (auth.isLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          return auth.isLoggedIn
              ? const MainNavigationScreen()
              : const LoginScreen();
        },
      ),
    );
  }
}

