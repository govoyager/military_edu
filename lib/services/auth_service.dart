import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:military_edu_app/services/database_service.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign Up
  Future<String?> signUp({required String email, required String password}) async {
    try {
      // 1. Create Auth User
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      // 2. Save User Data with Auto-Generated Username logic
      if (credential.user != null) {
        // Extract base username from email
        String baseName = email.split('@')[0];
        
        await DatabaseService().saveUserData(
          credential.user!.uid, 
          email, 
          null, 
          username: baseName, 
          role: 'user' // Default to normal user
        );
      }
      return null; // Success
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return "An unknown error occurred: $e";
    }
  }

  // Sign In
  Future<String?> signIn({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      if (credential.user != null) {
        await DatabaseService().saveUserData(credential.user!.uid, email, null);
      }
      return null; // Success
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return "An unknown error occurred.";
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Password Reset
  Future<String?> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return "An unknown error occurred.";
    }
  }
}
