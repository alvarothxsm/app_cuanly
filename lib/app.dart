import 'package:material_ui/material_ui.dart';

import 'core/app_colors.dart';
import 'core/app_data_refresh.dart';
import 'core/app_theme.dart';
import 'core/date_labels.dart';
import 'core/theme_controller.dart';
import 'screens/beranda/beranda_screen.dart';
import 'screens/laporan/laporan_screen.dart';
import 'screens/produk/produk_list_screen.dart';
import 'screens/profil/profil_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'services/product_service.dart';
import 'widgets/floating_bottom_nav.dart';

class CuanlyApp extends StatelessWidget {
  const CuanlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Cuanly',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  int _openDpCount = 0;
  late final ProductFilterNotifier _productFilter;
  late final ReportMonthNotifier _reportMonth;
  late final List<Widget> _pages;
  late final VoidCallback _dataRefreshListener = _loadBadgeCounts;

  @override
  void initState() {
    super.initState();
    AppDataRefresh.revision.addListener(_dataRefreshListener);
    _productFilter = ProductFilterNotifier();
    _reportMonth = ReportMonthNotifier();
    _pages = [
      BerandaScreen(
        onOpenProducts: _openProductTab,
        onOpenProfile: () => _selectTab(3),
        onOpenReport: _openReportTab,
      ),
      ProdukListScreen(
        filterNotifier: _productFilter,
        onOpenProducts: _openProductTab,
      ),
      LaporanMainScreen(monthNotifier: _reportMonth),
      const ProfilScreen(),
    ];
    _loadBadgeCounts();
  }

  @override
  void dispose() {
    AppDataRefresh.revision.removeListener(_dataRefreshListener);
    _productFilter.dispose();
    _reportMonth.dispose();
    super.dispose();
  }

  /// Badge data comes from the real product list (DP items still awaiting
  /// settlement). It stays hidden when there is genuinely nothing pending.
  Future<void> _loadBadgeCounts() async {
    final products = await const ProductService().fetchProducts();
    if (!mounted) return;
    final dpCount = products
        .where((product) => product.status == ProductStatus.dp)
        .length;
    if (dpCount != _openDpCount) {
      setState(() => _openDpCount = dpCount);
    }
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  void _openProductTab(int filter) {
    _productFilter.select(filter);
    _selectTab(1);
  }

  void _openReportTab(DateTime month) {
    _reportMonth.select(formatMonthYearId(month));
    _selectTab(2);
  }

  @override
  Widget build(BuildContext context) {
    final dpBadge = _openDpCount <= 0
        ? null
        : (_openDpCount > 9 ? '9+' : '$_openDpCount');

    return Scaffold(
      backgroundColor: context.appColors.background,
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _currentIndex,
        onSelected: _selectTab,
        items: [
          const FloatingNavItem(
            label: 'Beranda',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
          FloatingNavItem(
            label: 'Produk',
            icon: Icons.inventory_2_outlined,
            activeIcon: Icons.inventory_2_rounded,
            badge: dpBadge,
            badgeSemanticLabel: dpBadge == null
                ? null
                : '$_openDpCount produk DP menunggu pelunasan',
          ),
          const FloatingNavItem(
            label: 'Laporan',
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
          ),
          const FloatingNavItem(
            label: 'Profil',
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }
}
