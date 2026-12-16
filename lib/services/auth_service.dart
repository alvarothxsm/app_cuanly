import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/session_cache.dart';
import '../core/supabase_client.dart';

class AuthService {
  const AuthService();

  bool get isConfigured => isSupabaseConfigured;
  Session? get currentSession =>
      isConfigured ? supabase.auth.currentSession : null;
  User? get currentUser => isConfigured ? supabase.auth.currentUser : null;
  Stream<AuthState> get authStateChanges => supabase.auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) async {
    _ensureConfigured();
    // A new login must never inherit the previous account's in-memory data.
    SessionCache.clear();
    await supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Signs the user out and drops all per-account in-memory data.
  ///
  /// In demo mode (Supabase not configured) this only clears the local caches,
  /// which keeps the demo "Keluar" action usable.
  Future<void> signOut() async {
    if (isConfigured) {
      try {
        await supabase.auth.signOut();
      } finally {
        // Supabase clears the local session before revoking it remotely, so the
        // device is signed out even if the network call fails.
        SessionCache.clear();
      }
      return;
    }
    SessionCache.clear();
  }

  void _ensureConfigured() {
    if (!isSupabaseConfigured) {
      throw const AuthException(
        'Supabase belum dikonfigurasi. Jalankan dengan --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...',
      );
    }
  }

  /// Maps Supabase/network errors to friendly Indonesian messages.
  static String message(Object error) {
    if (error is AuthException) {
      final raw = error.message.toLowerCase();

      // Our own configuration message is already Indonesian.
      if (raw.contains('supabase belum dikonfigurasi')) return error.message;

      if (raw.contains('invalid login credentials') ||
          raw.contains('invalid credentials')) {
        return 'Email atau password salah.';
      }
      if (raw.contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Cek kotak masuk email kamu lalu coba lagi.';
      }
      if (raw.contains('already registered') ||
          raw.contains('already exists') ||
          raw.contains('user already registered')) {
        return 'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.';
      }
      if (raw.contains('password should be at least') ||
          raw.contains('password is too short') ||
          raw.contains('weak password')) {
        return 'Password terlalu lemah. Gunakan minimal 8 karakter.';
      }
      if (raw.contains('invalid email') ||
          raw.contains('validate email') ||
          raw.contains('email address')) {
        return 'Format email belum valid.';
      }
      if (raw.contains('rate limit') ||
          raw.contains('too many') ||
          raw.contains('over_email_send_rate_limit')) {
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      }
      if (raw.contains('signups not allowed') ||
          raw.contains('signup is disabled')) {
        return 'Pendaftaran sedang tidak tersedia. Coba lagi nanti.';
      }
      if (_looksLikeNetworkError(raw)) {
        return 'Tidak bisa terhubung. Periksa koneksi internet lalu coba lagi.';
      }
      return 'Terjadi kendala saat memproses akun. Coba lagi.';
    }

    if (_looksLikeNetworkError(error.toString().toLowerCase())) {
      return 'Tidak bisa terhubung. Periksa koneksi internet lalu coba lagi.';
    }
    return 'Terjadi kendala. Coba lagi.';
  }

  static bool _looksLikeNetworkError(String raw) {
    return raw.contains('network') ||
        raw.contains('socket') ||
        raw.contains('connection') ||
        raw.contains('failed host lookup') ||
        raw.contains('failed to fetch') ||
        raw.contains('timeout');
  }
}
