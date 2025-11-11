// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/auth_gate.dart';
import 'screens/home_screen.dart';
import 'screens/add_person_screen.dart';
import 'screens/audit_logs_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(IdScannerApp());
}

class IdScannerApp extends StatelessWidget {
  const IdScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider()..init(),
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'ID Scanner',
            theme: ThemeData(primarySwatch: Colors.blue),
            debugShowCheckedModeBanner: false,
            home: AuthGate(),
            routes: {
              HomeScreen.routeName: (_) => HomeScreen(),
              AddPersonScreen.routeName: (_) => AddPersonScreen(),
              AuditLogsScreen.routeName: (_) => AuditLogsScreen(),
            },
          );
        },
      ),
    );
  }
}
