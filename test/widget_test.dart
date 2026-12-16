import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cuanly/app.dart';
import 'package:cuanly/core/app_prefs.dart';
import 'package:cuanly/core/app_theme.dart';
import 'package:cuanly/screens/auth/login_screen.dart';
import 'package:cuanly/screens/beranda/widgets/dashboard_cards.dart';
import 'package:cuanly/screens/beranda/widgets/weekly_chart_card.dart';
import 'package:cuanly/screens/onboarding/onboarding_screen.dart';
import 'package:cuanly/services/report_service.dart';
import 'package:cuanly/widgets/floating_bottom_nav.dart';
import 'package:cuanly/widgets/ui_helpers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'AppPrefs defaults to unseen and resetOnboarding clears completion',
    () async {
      expect(await AppPrefs.hasCompletedOnboarding(), isFalse);

      await AppPrefs.markOnboardingCompleted();
      expect(await AppPrefs.hasCompletedOnboarding(), isTrue);

      await AppPrefs.resetOnboarding();
      expect(await AppPrefs.hasCompletedOnboarding(), isFalse);
    },
  );

  testWidgets('First launch shows onboarding and Lewati opens Login', (
    tester,
  ) async {
    await tester.pumpWidget(const CuanlyApp());

    // Splash holds for ~4s, then fades into the first screen.
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Catat pemasukan dan pengeluaran'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Selamat datang'), findsOneWidget);
  });

  testWidgets('Splash goes straight to Login when onboarding was seen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppPrefs.onboardingVersionKey: AppPrefs.onboardingVersion,
    });

    await tester.pumpWidget(const CuanlyApp());
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('A stale legacy onboarding flag cannot skip onboarding', (
    tester,
  ) async {
    // This is the exact stale state that used to send Splash straight to Login.
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppPrefs.legacyOnboardingCompletedKey: true,
    });

    await tester.pumpWidget(const CuanlyApp());
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('Splash navigates once and a late callback cannot override it', (
    tester,
  ) async {
    await tester.pumpWidget(const CuanlyApp());
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen), findsOneWidget);

    // Give any stray delayed callback more than the splash duration to fire.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('Floating bottom nav switches between all main tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MainShellScreen()),
    );
    await tester.pumpAndSettle();

    final navBar = find.byType(FloatingBottomNav);
    Finder navLabel(String label) =>
        find.descendant(of: navBar, matching: find.text(label));

    await tester.tap(navLabel('Produk'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola stok dan status produk'), findsOneWidget);

    await tester.tap(navLabel('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan performa bisnis kamu'), findsOneWidget);

    await tester.tap(navLabel('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola akun dan pengaturan tokomu'), findsOneWidget);

    await tester.tap(navLabel('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan keuangan'), findsOneWidget);
  });

  testWidgets('Onboarding Lanjut reaches Login on the third page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const OnboardingScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catat pemasukan dan pengeluaran'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Stok berkurang otomatis'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Laba bulanan tanpa hitung manual'), findsOneWidget);
    expect(find.text('Lewati'), findsNothing);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Completing onboarding persists and later boots to Login', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const OnboardingScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getInt(AppPrefs.onboardingVersionKey),
      AppPrefs.onboardingVersion,
    );

    // Simulate a cold start: the saved flag should skip onboarding.
    await tester.pumpWidget(const CuanlyApp());
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Profil shows Keluar and resets to Login after confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MainShellScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar'), findsOneWidget);

    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Yakin ingin keluar dari akun?'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets(
    'DashboardMetricRow renders Tersedia, DP, Sold in 3 equal Expanded columns',
    (tester) async {
      const summary = DashboardSummary(
        storeName: 'Toko Cuan',
        storeSubtitle: 'Ringkasan',
        monthlyProfit: 3500000,
        weeklyProfit: 1250000,
        productCount: 25,
        availableCount: 12,
        dpCount: 4,
        soldCount: 9,
        targetPercent: 72,
        weeklySeries: [100, 200, 150, 300, 250, 180, 70],
      );

      var tappedProducts = 0;
      var tappedDp = 0;
      var tappedSold = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: DashboardMetricRow(
                summary: summary,
                onProductsTap: () => tappedProducts++,
                onDpTap: () => tappedDp++,
                onSoldTap: () => tappedSold++,
              ),
            ),
          ),
        ),
      );

      final metricRow = find.descendant(
        of: find.byType(DashboardMetricRow),
        matching: find.byType(Row),
      );
      expect(metricRow, findsOneWidget);

      final expandedCards = find.descendant(
        of: metricRow,
        matching: find.byType(Expanded),
      );
      expect(expandedCards, findsNWidgets(3));

      expect(find.text('Tersedia'), findsOneWidget);
      expect(find.text('DP'), findsOneWidget);
      expect(find.text('Sold'), findsOneWidget);
      expect(find.text('Produk'), findsNothing);
      expect(find.text('Terjual'), findsNothing);

      expect(find.text('12'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);

      final cardRects = [
        tester.getRect(expandedCards.at(0)),
        tester.getRect(expandedCards.at(1)),
        tester.getRect(expandedCards.at(2)),
      ];

      // Same row (equal top & height) and strictly side-by-side left to right.
      expect(cardRects[0].top, closeTo(cardRects[1].top, 0.1));
      expect(cardRects[1].top, closeTo(cardRects[2].top, 0.1));
      expect(cardRects[0].height, closeTo(cardRects[1].height, 0.1));
      expect(cardRects[1].height, closeTo(cardRects[2].height, 0.1));
      expect(cardRects[0].width, closeTo(cardRects[1].width, 0.1));
      expect(cardRects[1].width, closeTo(cardRects[2].width, 0.1));
      expect(cardRects[0].right, lessThan(cardRects[1].left));
      expect(cardRects[1].right, lessThan(cardRects[2].left));

      expect(
        tester.getCenter(find.text('Tersedia')).dx,
        lessThan(tester.getCenter(find.text('DP')).dx),
      );
      expect(
        tester.getCenter(find.text('DP')).dx,
        lessThan(tester.getCenter(find.text('Sold')).dx),
      );

      // Verify icon, count, and label are horizontally centered inside each card.
      final cardIcons = find.descendant(
        of: metricRow,
        matching: find.byType(IconTile),
      );
      expect(cardIcons, findsNWidgets(3));
      const values = ['12', '4', '9'];
      const labels = ['Tersedia', 'DP', 'Sold'];
      for (var i = 0; i < 3; i++) {
        final centerX = cardRects[i].center.dx;
        expect(tester.getCenter(cardIcons.at(i)).dx, closeTo(centerX, 0.5));
        expect(
          tester.getCenter(find.text(values[i])).dx,
          closeTo(centerX, 0.5),
        );
        expect(
          tester.getCenter(find.text(labels[i])).dx,
          closeTo(centerX, 0.5),
        );
      }

      await tester.tap(find.text('Tersedia'));
      await tester.tap(find.text('DP'));
      await tester.tap(find.text('Sold'));
      expect(tappedProducts, 1);
      expect(tappedDp, 1);
      expect(tappedSold, 1);
    },
  );

  testWidgets(
    'Beranda cards, chart, and nav render without overflow on compact mobile',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const largeSummary = DashboardSummary(
        storeName: 'Toko Streetwear Nusantara',
        storeSubtitle: 'Ringkasan',
        monthlyProfit: 125000000,
        weeklyProfit: 18500000,
        productCount: 4753,
        availableCount: 1245,
        dpCount: 88,
        soldCount: 3420,
        targetPercent: 85,
        weeklySeries: [1200000, 4500000, 0, 8000000, 2500000, 1500000, 800000],
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    DashboardMetricRow(summary: largeSummary),
                    const SizedBox(height: 16),
                    WeeklyChartCard(weeklySeries: largeSummary.weeklySeries),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('1245'), findsOneWidget);
      expect(find.text('88'), findsOneWidget);
      expect(find.text('3420'), findsOneWidget);
      expect(find.text('Puncak'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainShellScreen()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Total laba bersih'), findsOneWidget);
      expect(find.text('Laba 7 hari terakhir'), findsOneWidget);
      expect(find.text('Tersedia'), findsOneWidget);
      expect(find.text('DP'), findsOneWidget);
      expect(find.text('Sold'), findsOneWidget);

      final avatarFinder = find.bySemanticsLabel('Buka profil');
      expect(avatarFinder, findsOneWidget);
      final avatarRect = tester.getRect(avatarFinder);
      final greetingRect = tester.getRect(find.text('Halo,'));
      final bellRect = tester.getRect(
        find.byIcon(Icons.notifications_none_rounded),
      );
      expect(avatarRect.right, closeTo(greetingRect.left - 12, 0.5));
      expect(greetingRect.right, lessThan(bellRect.left));

      await tester.tap(avatarFinder);
      await tester.pumpAndSettle();
      expect(find.text('Keluar'), findsOneWidget);
    },
  );
}
