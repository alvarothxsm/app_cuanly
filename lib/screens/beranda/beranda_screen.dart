import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../services/auth_service.dart';
import '../../services/report_service.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/load_error_card.dart';
import '../../widgets/ui_helpers.dart';
import '../profil/profil_screen.dart';
import 'widgets/dashboard_cards.dart';
import 'widgets/dashboard_hero_card.dart';
import 'widgets/weekly_chart_card.dart';

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key, this.onOpenProducts, this.onOpenProfile});

  /// Requests the Produk tab with a specific status filter.
  final ValueChanged<int>? onOpenProducts;

  /// Requests navigating to the Profil tab.
  final VoidCallback? onOpenProfile;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final _service = const ReportService();
  late Future<DashboardSummary> _future;
  late DateTime _selectedMonth;
  late final VoidCallback _dataRefreshListener = _reload;
  int? _selectedMonthProfit;
  int _monthRequestId = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _future = _service.fetchDashboard();
    AppDataRefresh.revision.addListener(_dataRefreshListener);
  }

  @override
  void dispose() {
    AppDataRefresh.revision.removeListener(_dataRefreshListener);
    super.dispose();
  }

  void _reload() =>
      setState(() => _future = _service.fetchDashboard(forceRefresh: true));

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _selectMonth(DateTime month) async {
    final requestId = ++_monthRequestId;
    try {
      final profit = await _service.fetchMonthProfit(month);
      if (!mounted || requestId != _monthRequestId) return;
      setState(() {
        _selectedMonth = month;
        _selectedMonthProfit = profit;
      });
    } catch (error) {
      if (!mounted || requestId != _monthRequestId) return;
      _snack(
        error is ReportLoadException
            ? error.message
            : 'Gagal memuat laba bulan itu',
      );
    }
  }

  void _openProfile() {
    final callback = widget.onOpenProfile;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilScreen()));
  }

  String? _avatarUrl() {
    final meta = const AuthService().currentUser?.userMetadata;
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

  String? _profileInitials(String storeName) {
    final user = const AuthService().currentUser;
    final meta = user?.userMetadata ?? const <String, dynamic>{};
    final metaName = (meta['store_name'] ?? meta['full_name'] ?? '')
        .toString()
        .trim();
    final email = user?.email?.trim() ?? '';
    final candidate = metaName.isNotEmpty
        ? metaName
        : (storeName.trim().isNotEmpty &&
                  storeName.trim() != DashboardSummary.empty.storeName
              ? storeName.trim()
              : (email.isNotEmpty ? email.split('@').first : ''));
    if (candidate.isEmpty) return null;

    final parts = candidate
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blue50,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<DashboardSummary>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const _BerandaSkeleton();
            }
            if (snap.hasError || !snap.hasData) {
              return Center(
                child: LoadErrorCard(
                  title: 'Gagal memuat beranda',
                  detail: snap.error?.toString(),
                  onRetry: _reload,
                ),
              );
            }
            final d = snap.data!;
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => _reload(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  kFloatingNavClearance + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(index: 0, child: _buildHeader(d)),
                    const SizedBox(height: 20),
                    StaggeredEntrance(index: 1, child: _buildHero(d)),
                    const SizedBox(height: 20),
                    StaggeredEntrance(index: 2, child: _buildMetrics(d)),
                    const SizedBox(height: 20),
                    StaggeredEntrance(index: 3, child: _buildWeeklyChart(d)),
                    const SizedBox(height: 20),
                    StaggeredEntrance(index: 4, child: _buildAttention(d)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(DashboardSummary d) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            _HeaderProfileAvatar(
              imageUrl: _avatarUrl(),
              initials: _profileInitials(d.storeName),
              onTap: _openProfile,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                d.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.blue700,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: () => _snack('Halaman notifikasi segera dibuat'),
              customBorder: const CircleBorder(),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.blue200.withValues(alpha: 0.75),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 20,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.blue700,
                      size: 22,
                    ),
                    Positioned(
                      top: 12,
                      right: 13,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.white,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(DashboardSummary d) => DashboardHeroCard(
    amount: _selectedMonthProfit ?? d.monthlyProfit,
    selectedMonth: _selectedMonth,
    onMonthSelected: _selectMonth,
    onDetailPressed: () => _snack('Detail ringkasan segera dibuat'),
  );

  Widget _buildMetrics(DashboardSummary d) => DashboardMetricRow(
    summary: d,
    onProductsTap: () => widget.onOpenProducts?.call(1),
    onSoldTap: () => widget.onOpenProducts?.call(3),
    onDpTap: () => widget.onOpenProducts?.call(2),
  );

  Widget _buildWeeklyChart(DashboardSummary d) =>
      WeeklyChartCard(weeklySeries: d.weeklySeries);

  Widget _buildAttention(DashboardSummary d) => DashboardAttentionList(
    summary: d,
    onLowStockTap: () => _snack('Buka daftar produk untuk cek stok'),
    onDpTap: () => _snack('Buka laporan DP untuk detail'),
  );
}

class _HeaderProfileAvatar extends StatelessWidget {
  const _HeaderProfileAvatar({
    required this.imageUrl,
    required this.initials,
    required this.onTap,
  });

  final String? imageUrl;
  final String? initials;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = initials != null
        ? Text(
            initials!,
            maxLines: 1,
            style: const TextStyle(
              color: AppColors.blue700,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          )
        : const Icon(Icons.person_rounded, color: AppColors.blue600, size: 22);

    return Semantics(
      button: true,
      label: 'Buka profil',
      child: Material(
        color: AppColors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.blue300.withValues(alpha: 0.75),
                width: 1.4,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 20,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: ColoredBox(
                color: AppColors.blue100,
                child: Center(
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(child: fallback),
                        )
                      : fallback,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BerandaSkeleton extends StatelessWidget {
  const _BerandaSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        kFloatingNavClearance + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              ShimmerBox(width: 48, height: 48, radius: 24),
              SizedBox(width: 12),
              ShimmerBox(width: 140, height: 15, radius: 8),
              Spacer(),
              ShimmerBox(width: 48, height: 48, radius: 24),
            ],
          ),
          const SizedBox(height: 20),
          const ShimmerBox(height: 190, radius: 28),
          const SizedBox(height: 20),
          Row(
            children: const [
              Expanded(child: ShimmerBox(height: 108, radius: 18)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 108, radius: 18)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 108, radius: 18)),
            ],
          ),
          const SizedBox(height: 20),
          const ShimmerBox(height: 260, radius: 24),
        ],
      ),
    );
  }
}
