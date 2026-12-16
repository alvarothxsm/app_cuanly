import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/app_colors.dart';
import '../../core/app_prefs.dart';
import '../../core/supabase_client.dart';
import '../../widgets/cuanly_logo.dart';
import '../auth/login_screen.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _entranceDuration = Duration(milliseconds: 4000);
  static const _minimumSplashDuration = Duration(milliseconds: 4000);

  static const List<Offset> _shardStarts = [
    Offset(-46, -46),
    Offset(46, -46),
    Offset(-46, 46),
    Offset(46, 46),
  ];

  static const List<Color> _shardColors = [
    AppColors.brandBlue900,
    AppColors.brandBlue600,
    AppColors.brandBlue500,
    AppColors.brandBlue500,
  ];

  static const double _emblemSize = 104;

  late final AnimationController _controller;

  late final Animation<double> _shardMove;
  late final Animation<double> _shardFadeIn;
  late final Animation<double> _shardFadeOut;

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;

  late final Animation<double> _brandFade;
  late final Animation<Offset> _brandSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _progressFade;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _entranceDuration);

    _shardMove = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.28, curve: Curves.easeOutCubic),
    );
    _shardFadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.16, curve: Curves.easeOutCubic),
    );
    _shardFadeOut = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.30, 0.40, curve: Curves.easeInOutCubic),
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.24, 0.50, curve: Curves.easeInOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.26, 0.60, curve: Curves.easeOutCubic),
      ),
    );

    _brandFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.46, 0.66, curve: Curves.easeOutCubic),
    );
    _brandSlide = Tween<Offset>(begin: const Offset(0, 0.45), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.46, 0.72, curve: Curves.easeOutCubic),
          ),
        );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.58, 0.78, curve: Curves.easeOutCubic),
    );
    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.45), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.58, 0.84, curve: Curves.easeOutCubic),
          ),
        );

    _progressFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.82, 0.96, curve: Curves.easeOutCubic),
    );

    _controller.forward();
    _bootstrap();
  }

  bool get _hasActiveSession {
    if (!isSupabaseConfigured) return false;
    try {
      return supabase.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _bootstrap() async {
    final minimumDisplay = Future<void>.delayed(_minimumSplashDuration);
    final hasCompletedOnboarding = await AppPrefs.hasCompletedOnboarding()
        .timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (!mounted) return;

    await minimumDisplay;
    if (!mounted || _hasNavigated) return;

    final hasActiveSession = _hasActiveSession;
    debugPrint(
      'Splash routing: session=$hasActiveSession, '
      'onboardingCompleted=$hasCompletedOnboarding',
    );

    final Widget destination;
    if (hasActiveSession) {
      destination = const MainShellScreen();
    } else if (hasCompletedOnboarding) {
      destination = const LoginScreen();
    } else {
      destination = const OnboardingScreen();
    }

    _navigateTo(destination);
  }

  void _navigateTo(Widget destination) {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.introBlue,
      body: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.introBlue)),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 180,
                    height: _emblemSize,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final move = _shardMove.value;
                            final opacity =
                                (_shardFadeIn.value * (1 - _shardFadeOut.value))
                                    .clamp(0.0, 1.0);
                            if (move == 1 && opacity == 0) {
                              return const SizedBox(
                                width: _emblemSize,
                                height: _emblemSize,
                              );
                            }
                            return Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < _shardStarts.length; i++)
                                  Opacity(
                                    opacity: opacity,
                                    child: Transform.translate(
                                      offset: _shardStarts[i] * (1 - move),
                                      child: _ColorShard(
                                        color: _shardColors[i],
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: const CuanlyLogo(
                              size: _emblemSize,
                              showShadow: false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeTransition(
                    opacity: _brandFade,
                    child: SlideTransition(
                      position: _brandSlide,
                      child: const Text(
                        'Cuanly',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: _taglineFade,
                    child: SlideTransition(
                      position: _taglineSlide,
                      child: Text(
                        'Catat untung, tanpa ribet',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 44),
                  FadeTransition(
                    opacity: _progressFade,
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorShard extends StatelessWidget {
  const _ColorShard({required this.color});

  static const double tileSize = 51.0;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
