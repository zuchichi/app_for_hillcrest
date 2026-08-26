import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Stream of user data
  Stream<UserModel?> get userModelStream {
    return _supabase.auth.onAuthStateChange.asyncMap((data) async {
      final user = data.session?.user;
      if (user == null) return null;
      
      try {
        final response = await _supabase
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
            
        return UserModel.fromMap(response);
      } catch (e) {
        return null;
      }
    });
  }

  // Sign up
  Future<String?> signUp({
    required String email,
    required String password,
    required String username,
    required String fullName,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password.trim(),
        data: {
          'username': username,
          'full_name': fullName,
        },
      );

      if (response.user != null) {
        // If session is null, it means email verification is required
        if (response.session == null) {
          return 'VERIFICATION_REQUIRED';
        }
        
        // If session exists, we are logged in. Profile is handled by DB Trigger.
        return null;
      }
      return 'User creation failed';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // Login
  Future<String?> login(String email, String password) async {
    try {
      await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null;
    } on AuthException catch (e) {
      return 'Invalid email or password. Please check your details and try again.';
    } catch (e) {
      return e.toString();
    }
  }

  // Logout
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Delete account
  Future<String?> deleteAccount(String password) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return 'No user logged in';

      await _supabase.from('profiles').delete().eq('id', user.id);
      // Supabase user deletion usually requires an Edge Function/Admin API
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Change password
  Future<String?> changePassword(String currentPassword, String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }
}
