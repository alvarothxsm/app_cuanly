import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/theme_controller.dart';
import '../../services/auth_service.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/ui_helpers.dart';
import '../auth/login_screen.dart';
import 'business_profile_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final _auth = const AuthService();
  bool _isSigningOut = false;

  Future<void> _confirmLogout() async {
    if (_isSigningOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: context.appColors.surface,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          icon: Icon(
            Icons.logout_rounded,
            color: context.appColors.blue600,
            size: 30,
          ),
          title: Text(
            'Keluar akun',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Yakin ingin keluar dari akun?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.appColors.blue500,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appColors.blue600,
                foregroundColor: AppColors.white,
                elevation: 0,
                minimumSize: const Size(104, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Keluar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSigningOut = true);
    try {
      // AuthService signs out of Supabase and clears cached account data.
      await _auth.signOut();
    } catch (_) {
      // Supabase removes the local session before revoking it remotely, so the
      // device is signed out even if the network call fails. Continue to Login.
    }
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Berhasil keluar dari akun.')));
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _placeholder(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final email = user?.email?.trim();
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final rawStoreName = (metadata['store_name'] ?? metadata['full_name'] ?? '')
        .toString()
        .trim();
    final fallbackName = (email != null && email.isNotEmpty)
        ? email.split('@').first
        : 'Akun Cuanly';
    final displayName = rawStoreName.isNotEmpty ? rawStoreName : fallbackName;
    final initial = displayName.isEmpty
        ? 'C'
        : displayName.substring(0, 1).toUpperCase();
    final emailLabel = (email == null || email.isEmpty)
        ? (_auth.isConfigured ? 'Belum masuk' : 'Mode demo')
        : email;

    final String accountStatus;
    if (!_auth.isConfigured) {
      accountStatus = 'Mode demo';
    } else if (user == null) {
      accountStatus = 'Belum masuk';
    } else if (user.emailConfirmedAt == null) {
      accountStatus = 'Menunggu verifikasi email';
    } else {
      accountStatus = 'Terverifikasi';
    }

    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            kFloatingNavClearance + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaggeredEntrance(
                index: 0,
                child: _buildHeader(
                  displayName: displayName,
                  emailLabel: emailLabel,
                  initial: initial,
                  status: accountStatus,
                ),
              ),
              const SizedBox(height: 20),
              StaggeredEntrance(
                index: 1,
                child: _buildMenuCard(displayName: displayName),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required String displayName,
    required String emailLabel,
    required String initial,
    required String status,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandBlue700,
            AppColors.brandBlue600,
            AppColors.brandBlue500,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: context.appColors.blue600.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profil',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kelola akun dan pengaturan tokomu',
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.70),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.30),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      emailLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.70),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 13,
                            color: AppColors.white.withValues(alpha: 0.90),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.white.withValues(alpha: 0.95),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({required String displayName}) {
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          _MenuRow(
            icon: Icons.storefront_outlined,
            label: 'Profil usaha',
            subtitle: displayName,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BusinessProfileScreen(),
              ),
            ),
          ),
          const _MenuDivider(),
          _MenuRow(
            icon: ThemeController.isDark
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            label: 'Mode gelap',
            subtitle: ThemeController.isDark ? 'Aktif' : 'Nonaktif',
            onTap: () async {
              await ThemeController.setDark(!ThemeController.isDark);
              if (mounted) setState(() {});
            },
          ),
          const _MenuDivider(),
          _MenuRow(
            icon: Icons.help_outline_rounded,
            label: 'Bantuan',
            onTap: () => _placeholder('Pusat bantuan segera dibuat'),
          ),
          const _MenuDivider(),
          _MenuRow(
            icon: Icons.logout_rounded,
            label: 'Keluar',
            onTap: _isSigningOut ? null : _confirmLogout,
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(
          children: [
            IconTile(icon: icon, size: 40, iconSize: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: context.appColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.blue500,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: context.appColors.blue300,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 62),
      child: Divider(height: 1),
    );
  }
}
