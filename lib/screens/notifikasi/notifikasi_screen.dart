import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../services/notification_service.dart';
import '../../services/product_service.dart';
import '../../widgets/ui_helpers.dart';

/// Shows low-stock products and unpaid DP items from existing product data.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key, this.onOpenProducts});

  /// Opens the Produk tab with a status filter (1 = Tersedia, 2 = DP).
  final ValueChanged<int>? onOpenProducts;

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final _service = const NotificationService();
  late Future<StoreNotifications> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetch();
  }

  void _reload() {
    setState(() {
      _future = _service.fetch(forceRefresh: true);
    });
  }

  void _openProductTab(int filter) {
    Navigator.of(context).pop();
    widget.onOpenProducts?.call(filter);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(
        backgroundColor: context.appColors.background,
        surfaceTintColor: AppColors.transparent,
        centerTitle: true,
        title: Text(
          'Notifikasi',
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
        child: FutureBuilder<StoreNotifications>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: ListSkeleton(count: 4),
              );
            }
            if (snap.hasError || !snap.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          color: context.appColors.textSecondary,
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Gagal memuat notifikasi',
                          style: TextStyle(
                            color: context.appColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: _reload,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final data = snap.data!;
            if (data.isEmpty) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: EmptyStateCard(
                  icon: Icons.notifications_none_rounded,
                  title: 'Belum ada notifikasi',
                  subtitle: 'Semua stok dan pembayaran DP aman.',
                ),
              );
            }
            return RefreshIndicator(
              color: context.appColors.primary,
              onRefresh: () async => _reload(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  if (data.lowStock.isNotEmpty) ...[
                    _SectionTitle(label: 'Produk menipis'),
                    const SizedBox(height: 8),
                    _NotificationCard(
                      children: [
                        for (var i = 0; i < data.lowStock.length; i++) ...[
                          if (i > 0) const _RowDivider(),
                          _NotificationRow(
                            icon: Icons.inventory_2_outlined,
                            title: data.lowStock[i].name,
                            subtitle:
                                'Stok tersisa ${data.lowStock[i].stock}',
                            onTap: () => _openProductTab(1),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (data.unpaidDp.isNotEmpty) ...[
                    _SectionTitle(label: 'DP belum lunas'),
                    const SizedBox(height: 8),
                    _NotificationCard(
                      children: [
                        for (var i = 0; i < data.unpaidDp.length; i++) ...[
                          if (i > 0) const _RowDivider(),
                          _NotificationRow(
                            icon: Icons.payments_outlined,
                            title: data.unpaidDp[i].name,
                            subtitle: _dpSubtitle(data.unpaidDp[i]),
                            onTap: () => _openProductTab(2),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String _dpSubtitle(Product product) {
  final customer = product.customerName.trim();
  final remaining = product.dpRemaining > 0
      ? 'Sisa ${formatRupiah(product.dpRemaining)}'
      : 'Menunggu pelunasan';
  return customer.isEmpty ? remaining : '$customer · $remaining';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: context.appColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      border: Border.all(color: context.appColors.blue100),
      child: Column(children: children),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: context.appColors.blue100,
      indent: 16,
      endIndent: 16,
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              IconTile(
                icon: icon,
                size: 36,
                iconSize: 18,
                radius: 11,
                background: context.appColors.blue100,
                foreground: context.appColors.blue600,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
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
      ),
    );
  }
}
