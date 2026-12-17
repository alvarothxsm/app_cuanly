import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../core/app_radius.dart';
import '../../core/gallery_image_picker.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/ui_helpers.dart';
import '../../widgets/user_avatar.dart';

/// Simple business profile for a single-user internal app.
class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _auth = const AuthService();
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _avatarUrlOverride;

  String? get _avatarUrl => _avatarUrlOverride ?? _auth.avatarUrl;

  String get _initial {
    final name = _auth.storeName;
    return name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase();
  }

  Future<void> _pickPhoto() async {
    if (_isSaving || _isUploadingPhoto) return;
    XFile? picked;
    try {
      picked = await pickGalleryImage(maxWidth: 1024);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Tidak bisa membuka galeri. Coba lagi.');
      return;
    }
    if (picked == null) return;

    final Uint8List bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (_) {
      if (!mounted) return;
      _showMessage('Tidak bisa membaca foto. Coba lagi.');
      return;
    }
    if (!mounted) return;
    setState(() => _isUploadingPhoto = true);
    try {
      final url = await _auth.uploadAvatar(
        bytes: bytes,
        fileName: picked.name,
      );
      if (!mounted) return;
      setState(() {
        _isUploadingPhoto = false;
        _avatarUrlOverride = url;
      });
      AppDataRefresh.notifyChanged();
      _showMessage('Foto profil disimpan.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      final message = error is AuthException
          ? AuthService.message(error)
          : 'Gagal mengunggah foto profil. Coba lagi.';
      _showMessage(message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editStoreName() async {
    if (_isSaving) return;
    final controller = TextEditingController(text: _auth.storeName);
    String? errorText;

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> save() async {
              final trimmed = controller.text.trim();
              if (trimmed.isEmpty) {
                setDialogState(() {
                  errorText = 'Nama usaha tidak boleh kosong';
                });
                return;
              }
              setDialogState(() => errorText = null);
              Navigator.of(dialogContext).pop(trimmed);
            }

            return AlertDialog(
              backgroundColor: context.appColors.surface,
              surfaceTintColor: AppColors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              title: Text(
                'Ubah nama usaha',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => save(),
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Nama usaha',
                  errorText: errorText,
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                SizedBox(
                  width: 104,
                  child: AppButton(label: 'Simpan', onPressed: save),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (newName == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await _auth.updateStoreName(newName);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final message = error is AuthException
          ? AuthService.message(error)
          : 'Gagal menyimpan nama usaha. Coba lagi.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    // Tell Beranda and Profil to reload the new store name.
    AppDataRefresh.notifyChanged();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Nama usaha disimpan.')));
  }

  Widget _buildAvatar() {
    return Center(
      child: Stack(
        children: [
          Container(
            width: 104,
            height: 104,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.appColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: context.appColors.blue200),
              boxShadow: [
                BoxShadow(
                  color: context.appColors.shadow,
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                UserAvatar(
                  imageUrl: _avatarUrl,
                  initial: _initial,
                  size: 96,
                  backgroundColor: context.appColors.blue100,
                  foregroundColor: context.appColors.blue700,
                  fontSize: 36,
                ),
                if (_isUploadingPhoto)
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: context.appColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Semantics(
              button: true,
              label: 'Ubah foto profil',
              child: Material(
                color: context.appColors.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: (_isSaving || _isUploadingPhoto) ? null : _pickPhoto,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storeName = _auth.storeName;
    final email = _auth.currentUser?.email?.trim() ?? '';

    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(
        backgroundColor: context.appColors.background,
        surfaceTintColor: AppColors.transparent,
        centerTitle: true,
        title: Text(
          'Profil usaha',
          style: TextStyle(
            color: context.appColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              _buildAvatar(),
              const SizedBox(height: 18),
              AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconTile(
                      icon: Icons.storefront_outlined,
                      size: 44,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Informasi usaha',
                        style: TextStyle(
                          color: context.appColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Nama usaha',
                        style: TextStyle(
                          color: context.appColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving ? null : _editStoreName,
                      tooltip: 'Ubah nama usaha',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.edit_outlined,
                        color: context.appColors.blue600,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  storeName,
                  style: TextStyle(
                    color: context.appColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Email akun',
                    style: TextStyle(
                      color: context.appColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}
