import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository = AuthRepository();

  bool _isLoading = false;
  // NEW: State to track if the current user is an admin
  bool _isAdmin = false;

  bool get isLoading => _isLoading;
  bool get isAdmin => _isAdmin;

  // We intercept the stream to check the email whenever auth state changes
  Stream<User?> get authStateStream {
    return _repository.authStateChanges.map((user) {
      if (user != null) {
        // SET YOUR ADMIN EMAIL HERE
        _isAdmin = (user.email == 'admin@ntc.com');
      } else {
        _isAdmin = false;
      }
      return user;
    });
  }

  Future<bool> login(
    String email,
    String password,
    BuildContext context,
  ) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.signIn(email, password);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Login failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  Future<bool> signUp(
    String email,
    String password,
    BuildContext context,
  ) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.signUp(email, password);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Signup failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.signOut();
    _isAdmin = false;
    notifyListeners();
  }
}
