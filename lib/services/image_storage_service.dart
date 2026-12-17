import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../core/supabase_client.dart';
import '../core/supabase_diagnostics.dart';

/// Shared upload/delete helpers for public Supabase Storage images.
///
/// Files always go into a folder named after the signed-in user's id.
class ImageStorageService {
  const ImageStorageService();

  /// Storage bucket for product photos and profile photos.
  static const productImageBucket = String.fromEnvironment(
    'SUPABASE_PRODUCT_BUCKET',
    defaultValue: 'product-images',
  );

  /// Uploads [bytes] into `<userId>/<timestamp>.<ext>` and returns its public
  /// URL. Returns `null` when Supabase is not configured or nobody is signed in.
  Future<String?> uploadImage({
    required Uint8List bytes,
    required String fileName,
    String bucket = productImageBucket,
  }) async {
    if (!isSupabaseConfigured) return null;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;

    final extension = _imageExtension(fileName);
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await supabase.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentTypeFor(extension),
            upsert: true,
          ),
        );
    return supabase.storage.from(bucket).getPublicUrl(path);
  }

  /// Deletes a previously uploaded image when possible. Best effort only.
  Future<void> deleteImage(
    String? imageUrl, {
    String bucket = productImageBucket,
  }) async {
    if (!isSupabaseConfigured) return;
    final path = storagePathFromImageUrl(imageUrl, bucket: bucket);
    if (path == null) return;
    try {
      await supabase.storage.from(bucket).remove([path]);
    } catch (error) {
      logCuanlyWarning('Gagal menghapus gambar dari storage: $error');
    }
  }

  static String? storagePathFromImageUrl(
    String? imageUrl, {
    String bucket = productImageBucket,
  }) {
    final raw = (imageUrl ?? '').trim();
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    final segments = uri.pathSegments;
    final bucketIndex = segments.indexOf(bucket);
    if (bucketIndex < 0 || bucketIndex >= segments.length - 1) return null;
    return segments.sublist(bucketIndex + 1).join('/');
  }
}

String _imageExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return 'jpg';
  final extension = fileName.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' || 'png' || 'webp' || 'heic' => extension,
    _ => 'jpg',
  };
}

String _contentTypeFor(String extension) => switch (extension) {
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  _ => 'image/jpeg',
};
