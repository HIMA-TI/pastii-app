import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  // Singleton instance
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // IMPORTANT: Replace this with your Web Client ID from Google Cloud Console.
    serverClientId: '19797765617-qq4r788oh7t66aakggjtabjm03ec5tvj.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Handles the complete Login Flow:
  /// 1. Google Sign-In
  /// 2. Domain Filter
  /// 3. Supabase Auth
  /// 4. Whitelist/Active Check
  Future<AuthResponse> signInWithGoogle() async {
    try {
      // 1. Trigger Google Sign In
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthException('Google Sign-In was canceled by user.');
      }

      // 2. Domain Filter
      // NIM Format: [Year: 4][Prodi: 3][Sequence: 3+]@uniku.ac.id
      // Restriction: Only 2024 & 2025 angkatan, Prodi 081 (TI)
      final String email = googleUser.email;
      final RegExp nimRegex = RegExp(r'^(2024|2025)081\d+@uniku\.ac\.id$');
      
      if (!nimRegex.hasMatch(email)) {
         await _googleSignIn.signOut();
         throw const AuthException(
           'Access Restricted. Only Hima TI members from 2024 & 2025 cohorts are allowed (Format: 202x081...@uniku.ac.id).',
         );
      }

      // 3. Obtain tokens from Google
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? accessToken = googleAuth.accessToken;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        await _googleSignIn.signOut();
        throw const AuthException('No ID Token found from Google Sign-In.');
      }

      // 4. Authenticate with Supabase
      // Using signInWithIdToken is the recommended way for mobile apps with Supabase
      final AuthResponse response = await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final User? user = response.user;
      if (user == null) {
        throw const AuthException('Supabase Authentication failed.');
      }

      // 5. Whitelist & Active Check
      await _checkWhitelist(user.id, email);

      return response;
    } catch (e) {
      // Ensure we don't leave a partial session if anything fails logic-wise
      // But only if we actually signed in to Supabase. 
      // Safe to just call signOut which handles both.
      if (e is! AuthException || e.message != 'Google Sign-In was canceled by user.') {
         await signOut(); // Clear any partial state
      }
      rethrow;
    }
  }

  /// Checks if the user exists in 'profiles' table and is active
  Future<void> _checkWhitelist(String userId, String email) async {
    try {
      // Query the profiles table
      // We accept either matching ID (best) or Email (fallback during strict checks)
      // The requirement: "Check if the email exists AND is_active is true."
      // We will check by ID which is more secure if RLS is on, but the record must exist.
      
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data == null) {
        throw const AuthException('Access Denied: You are not registered in the Member Whitelist.');
      }

      // Check status (Aligning with SQL Schema provided: 'PENDING', 'ACTIVE', 'SUSPENDED', 'REJECTED')
      // Original requirement mentioned 'is_active', but SQL schema uses 'status'.
      final String? status = data['status'];
      
      if (status != 'ACTIVE') {
        throw AuthException('Access Denied: Account status is $status.');
      }

    } catch (e) {
      if (e is AuthException) rethrow;
      // Handle generic DB errors
      throw AuthException('Whitelist Check Failed: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _supabase.auth.signOut();
  }

  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;
}
