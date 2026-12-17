import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/session_cache.dart';
import '../core/supabase_client.dart';
import 'image_storage_service.dart';
import 'report_service.dart' show defaultStoreName;

class AuthService {
  const AuthService();

  static const _networkErrorMessage =
      'Tidak bisa terhubung. Periksa koneksi internet lalu coba lagi.';

  bool get isConfigured => isSupabaseConfigured;
  Session? get currentSession =>
      isConfigured ? supabase.auth.currentSession : null;
  User? get currentUser => isConfigured ? supabase.auth.currentUser : null;
  Stream<AuthState> get authStateChanges => supabase.auth.onAuthStateChange;

  /// Store name shared by every screen. Falls back to [defaultStoreName].
  String get storeName {
    final meta = currentUser?.userMetadata;
    final name = (meta?['store_name'] ?? meta?['full_name'] ?? '')
        .toString()
        .trim();
    return name.isEmpty ? defaultStoreName : name;
  }

  /// Profile photo URL from the user's metadata, if it is a valid http(s) URL.
  String? get avatarUrl {
    final meta = currentUser?.userMetadata;
    if (meta == null) return null;
    for (final key in const [
      'avatar_url',
      'picture',
      'photo_url',
      'image_url',
    ]) {
      final raw = (meta[key] ?? '').toString().trim();
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        return raw;
      }
    }
    return null;
  }

  /// Uploads a profile photo to the user's folder and saves its URL in the
  /// user's metadata. Returns the new public URL.
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
  }) async {
    _ensureConfigured();
    final userId = currentUser?.id;
    if (userId == null) {
      throw const AuthException('Sesi tidak ditemukan. Silakan masuk ulang.');
    }
    final oldUrl = avatarUrl;
    final url = await const ImageStorageService().uploadImage(
      bytes: bytes,
      fileName: fileName,
    );
    if (url == null) {
      throw const AuthException('Gagal mengunggah foto profil. Coba lagi.');
    }
    await supabase.auth.updateUser(
      UserAttributes(data: {'avatar_url': url}),
    );
    if (oldUrl != null && oldUrl != url) {
      await const ImageStorageService().deleteImage(oldUrl);
    }
    return url;
  }

  /// Saves the store name to the signed-in user's Supabase metadata.
  Future<void> updateStoreName(String name) async {
    _ensureConfigured();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Nama usaha tidak boleh kosong.');
    }
    await supabase.auth.updateUser(
      UserAttributes(data: {'store_name': trimmed}),
    );
  }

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
      if (_looksLikeNetworkError(raw)) return _networkErrorMessage;
      return 'Terjadi kendala saat memproses akun. Coba lagi.';
    }

    if (_looksLikeNetworkError(error.toString().toLowerCase())) {
      return _networkErrorMessage;
    }
    return 'Terjadi kendala. Coba lagi.';
  }

  static bool _looksLikeNetworkError(String raw) => const [
    'network',
    'socket',
    'connection',
    'failed host lookup',
    'failed to fetch',
    'timeout',
  ].any(raw.contains);
}
