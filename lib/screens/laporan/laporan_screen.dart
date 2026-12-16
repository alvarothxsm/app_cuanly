import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../services/product_service.dart';
import '../../services/report_service.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/load_error_card.dart';
import '../../widgets/ui_helpers.dart';
import 'widgets/report_hero_card.dart';
import 'widgets/report_tabs.dart';
import 'widgets/transaction_list.dart';

class LaporanMainScreen extends StatefulWidget {
  const LaporanMainScreen({super.key});

  @override
  State<LaporanMainScreen> createState() => _LaporanMainScreenState();
}

class _LaporanMainScreenState extends State<LaporanMainScreen> {
  final _service = const ReportService();
  int _tab = 0;
  late String _month;
  late final List<String> _months;
  late Future<ReportSummary> _future;
  late final VoidCallback _dataRefreshListener = _reload;
  static const _tabs = ['Bulan', 'Pembeli', 'DP', 'Rekap'];
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _months = List.generate(6, (i) {
      final date = DateTime(now.year, now.month - i);
      return '${_monthNames[date.month - 1]} ${date.year}';
    });
    _month = _months.first;
    _future = _service.fetchReport(_month);
    AppDataRefresh.revision.addListener(_dataRefreshListener);
  }

  @override
  void dispose() {
    AppDataRefresh.revision.removeListener(_dataRefreshListener);
    super.dispose();
  }

  void _reload() => setState(
    () => _future = _service.fetchReport(_month, forceRefresh: true),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<ReportSummary>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: ListSkeleton(count: 4),
              );
            }
            if (snap.hasError) {
              return Center(
                child: LoadErrorCard(
                  title: 'Gagal memuat laporan',
                  detail: snap.error?.toString(),
                  onRetry: _reload,
                ),
              );
            }
            final r = snap.data ?? ReportSummary.empty;
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => _reload(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  kFloatingNavClearance + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(index: 0, child: _buildHeader()),
                    const SizedBox(height: 18),
                    StaggeredEntrance(index: 1, child: _buildTabs()),
                    const SizedBox(height: 20),
                    StaggeredEntrance(
                      index: 2,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final curved = CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          );
                          return FadeTransition(
                            opacity: curved,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.03),
                                end: Offset.zero,
                              ).animate(curved),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey<int>(_tab),
                          child: _buildContent(r),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Laporan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Ringkasan performa bisnis kamu',
                style: TextStyle(
                  color: AppColors.blue500,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _month,
              isDense: true,
              dropdownColor: AppColors.white,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AppColors.blue500,
              ),
              borderRadius: BorderRadius.circular(18),
              style: const TextStyle(
                color: AppColors.blue700,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              selectedItemBuilder: (context) => _months
                  .map(
                    (m) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        m,
                        style: const TextStyle(
                          color: AppColors.blue700,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              items: _months
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _month = v;
                  _future = _service.fetchReport(_month, forceRefresh: true);
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tabWidth = (constraints.maxWidth - 8) / _tabs.length;
        return Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.blue50,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: _tab * tabWidth,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [AppColors.blue600, AppColors.blue500],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.blue600.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(_tabs.length, (i) {
                  final selected = _tab == i;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _tab = i),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            color: selected
                                ? AppColors.white
                                : AppColors.blue700,
                            fontSize: 12.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                          child: Text(_tabs[i]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(ReportSummary r) => switch (_tab) {
    1 => PembeliTab(report: r, revenueLabel: _short(r.revenue)),
    2 => DpTab(report: r),
    3 => RekapTab(month: _month, report: r),
    _ => _buildBulan(r),
  };

  Widget _buildBulan(ReportSummary r) {
    if (r.transactions.isEmpty &&
        r.revenue == 0 &&
        r.cogs == 0 &&
        r.expense == 0 &&
        r.dpReceived == 0 &&
        r.dpOutstanding == 0) {
      return const EmptyStateCard(
        icon: Icons.bar_chart_rounded,
        title: 'Belum ada data laporan',
        subtitle: 'Catat transaksi pertamamu untuk melihat ringkasan di sini.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReportHeroCard(
          month: _month,
          netProfit: r.netProfit,
          revenueLabel: _short(r.revenue),
          cogsLabel: _short(r.cogs),
          expenseLabel: _short(r.expense),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Rincian keuangan',
          subtitle: '',
          child: FinancialBreakdown(report: r),
        ),
      ],
    );
  }
}

String _short(int value) {
  if (value >= 1000000) {
    final m = value / 1000000;
    final s = m.toStringAsFixed(m.truncateToDouble() == m ? 0 : 1);
    return 'Rp $s jt';
  }
  if (value >= 1000) return 'Rp ${(value / 1000).round()} rb';
  return formatRupiah(value);
}
