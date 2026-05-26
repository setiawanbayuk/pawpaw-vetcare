import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// Konfigurasi Firebase yang di-generate otomatis oleh Flutterfire
import 'firebase_options.dart';

// --- IMPORT PROVIDER ---
import 'features/patients/pet_provider.dart';
import 'features/inventory/inventory_provider.dart';

// --- IMPORT SCREEN ---
import 'features/dashboard/main_navigation_screen.dart';
import 'core/theme.dart';
import 'features/pos/pos_provider.dart';

void main() async {
  // Wajib dipanggil sebelum inisialisasi hal-hal yang bersifat asinkron (seperti Firebase)
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase dengan opsi default sesuai platform (Web/Android/iOS)
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    // MultiProvider membungkus aplikasi agar semua data state bisa dibagikan secara global
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PetProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => PosProvider()),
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
      home: const MainNavigationScreen(),
    );
  }
}
