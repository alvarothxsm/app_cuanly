import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_prefs.dart';
import '../../widgets/app_button.dart';
import '../auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isLeaving = false;
  bool _isAdvancing = false;

  static const List<_OnboardingData> _pages = [
    _OnboardingData(
      icon: Icons.payments_outlined,
      headline: 'Catat pemasukan dan pengeluaran',
      subtitle: 'Cepat dan rapi, langsung dari HP.',
    ),
    _OnboardingData(
      icon: Icons.inventory_2_outlined,
      headline: 'Stok berkurang otomatis',
      subtitle: 'Klik terjual, stok langsung diperbarui.',
    ),
    _OnboardingData(
      icon: Icons.show_chart_rounded,
      headline: 'Laba bulanan tanpa hitung manual',
      subtitle: 'Lihat untung bersih setiap bulan.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);

    await AppPrefs.markOnboardingCompleted();
    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _handleNext() {
    if (_isLeaving || _isAdvancing) return;

    if (_currentPage >= _pages.length - 1) {
      _finishOnboarding();
      return;
    }

    if (!_pageController.hasClients) return;
    setState(() => _isAdvancing = true);
    _pageController
        .nextPage(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (!mounted) return;
          setState(() => _isAdvancing = false);
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) =>
                    _OnboardingPage(data: _pages[index], index: index),
              ),
            ),
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    final isLastPage = _currentPage == _pages.length - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PageIndicator(count: _pages.length, currentIndex: _currentPage),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 170,
              child: AppButton(
                label: isLastPage ? 'Mulai' : 'Lanjut',
                onPressed: (_isLeaving || _isAdvancing) ? null : _handleNext,
                borderRadius: 999,
                height: 54,
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: isLastPage
                ? null
                : TextButton(
                    onPressed: _isLeaving ? null : _finishOnboarding,
                    style: TextButton.styleFrom(
                      foregroundColor: context.appColors.blue700,
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Lewati'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingData data;
  final int index;

  const _OnboardingPage({required this.data, required this.index});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 62,
          child: Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.brandBlue700,
                  AppColors.brandBlue600,
                  AppColors.brandBlue500,
                ],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final badgeSize = (constraints.maxHeight * 0.58).clamp(
                  96.0,
                  200.0,
                );
                return Stack(
                  children: [
                    Center(
                      child: Container(
                        width: badgeSize,
                        height: badgeSize,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(badgeSize * 0.28),
                        ),
                        child: Icon(
                          data.icon,
                          color: AppColors.introNavy,
                          size: badgeSize * 0.44,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Expanded(
          flex: 38,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 0),
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      data.headline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.appColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        height: 1.20,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.appColors.blue500,
                        fontSize: 14,
                        height: 1.55,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PageIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;

  const _PageIndicator({required this.count, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 34 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.introCyan
                : context.appColors.introDotInactive,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}

class _OnboardingData {
  final IconData icon;
  final String headline;
  final String subtitle;

  const _OnboardingData({
    required this.icon,
    required this.headline,
    required this.subtitle,
  });
}
