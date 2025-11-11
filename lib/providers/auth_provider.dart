// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_service.dart';

/// AuthProvider يستمع لحالة المصادقة ويحدد ما إن كان المستخدم admin.
/// يستخدم FirebaseService للتحقق من المستند users/{uid}.
class AuthProvider extends ChangeNotifier {
  final FirebaseService _fb = FirebaseService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? user;
  bool isAdmin = false;
  bool loading = true;

  AuthProvider() {
    init();
  }

  void init() {
    print('[AuthProvider] init -> start listening to auth state changes');
    _auth.authStateChanges().listen((u) async {
      print('[AuthProvider] authStateChanges -> user = $u');
      user = u;
      if (user != null) {
        try {
          isAdmin = await _fb.isAdmin();
          print('[AuthProvider] isAdmin = $isAdmin for uid=${user!.uid}');
        } catch (e) {
          print('[AuthProvider] error checking isAdmin: $e');
          isAdmin = false;
        }
      } else {
        isAdmin = false;
      }
      loading = false;
      notifyListeners();
    }, onError: (err) {
      print('[AuthProvider] authStateChanges error: $err');
      loading = false;
      notifyListeners();
    });
  }

  Future<void> signIn(String email, String password) async {
    try {
      loading = true;
      notifyListeners();
      await _fb.signIn(email.trim(), password);
      // authStateChanges listener سيقوم بتحديث isAdmin
    } on FirebaseAuthException catch (e) {
      print('[AuthProvider] signIn FirebaseAuthException: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      print('[AuthProvider] signIn error: $e');
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _fb.signOut();
    // authStateChanges سيقوم بتحديث الحالة بعد تسجيل الخروج
  }
}
