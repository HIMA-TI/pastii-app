import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthService {
  // Singleton instance
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String clientIdAndroid = '522810815796-ujfu5hdi2bli3d9q8fd4apu7vobc12hd.apps.googleusercontent.com';
  static const String clientIdWeb = '522810815796-vionk01vi7qohk238gjnshusd07ru1ao.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? clientIdWeb : null,
    serverClientId: kIsWeb ? clientIdWeb : null,
    scopes: ['email', 'profile', 'openid'],
  );
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Handles the complete Login Flow:
  /// 1. Google Sign-In
  /// 2. Domain Filter
  /// 3. Supabase Auth
  /// 4. Whitelist/Active Check
  Future<AuthResponse?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // JALAN TOL KHUSUS WEB: Gunakan OAuth bawaan Supabase
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
        );
        return null;
      } else {
        // JALAN BIASA KHUSUS ANDROID/MOBILE
        // 1. Trigger Google Sign In
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) return null; // User membatalkan login

        // 2. Strict Domain & Cohort Filter
        final email = googleUser.email.trim();
        final isUnikuEmail = email.endsWith('@uniku.ac.id');
        final isTargetCohort = email.startsWith('2024') || email.startsWith('2025');

        if (!isUnikuEmail || !isTargetCohort) {
          await _googleSignIn.signOut();
          throw const AuthException(
            'Akses Ditolak: Gunakan email @uniku.ac.id angkatan 2024 atau 2025.',
          );
        }

        // 3. Obtain tokens from Google
        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;
        final String? accessToken = googleAuth.accessToken;
        final String? idToken = googleAuth.idToken;

        if (idToken == null) {
          await _googleSignIn.signOut();
          throw const AuthException('No ID Token found from Google Sign-In.');
        }

        // 4. Authenticate with Supabase
        final AuthResponse response = await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );

        final User? user = response.user;
        if (user == null) {
          throw const AuthException('Supabase Authentication failed.');
        }

        // 5. Initialize Profile & Status
        await getUserStatus(user.id, email);

        return response;
      }
    } catch (e) {
      // Ensure we don't leave a partial session if anything fails logic-wise
      // But only if we actually signed in to Supabase.
      // Safe to just call signOut which handles both.
      if (e is! AuthException ||
          e.message != 'Google Sign-In was canceled by user.') {
        await signOut(); // Clear any partial state
      }
      rethrow;
    }
  }

  /// Gets the user profile status, and inserts a pending profile if it doesn't exist
  Future<String> getUserStatus(String userId, String email) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data == null) {
        // First login -> Insert profile with PENDING status
        await _supabase.from('profiles').insert({
          'id': userId,
          'email': email,
          'status': 'PENDING',
        });
        return 'PENDING';
      }

      return (data['status'] as String?)?.toUpperCase() ?? 'PENDING';
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Failed to check user status: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _supabase.auth.signOut();
  }

  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;
}
