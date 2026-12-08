import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'models/project_models.dart';
import 'screens/login_page.dart';
import 'screens/project_list_page.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.init();
  final savedUser = await AuthService.getCurrentUser();
  runApp(KontrakGuardApp(initialUser: savedUser));
}

class KontrakGuardApp extends StatelessWidget {
  final AppUser? initialUser;

  const KontrakGuardApp({super.key, this.initialUser});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KontrakGuard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: initialUser != null
          ? ProjectListPage(currentUser: initialUser!)
          : const LoginPage(),
    );
  }
}