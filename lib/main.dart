import 'package:flutter/material.dart';
import 'screens/project_list_page.dart';

void main() {
  runApp(const KontrakGuardApp());
}

class KontrakGuardApp extends StatelessWidget {
  const KontrakGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KontrakGuard - Manajemen Proyek',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const ProjectListPage(),
    );
  }
}