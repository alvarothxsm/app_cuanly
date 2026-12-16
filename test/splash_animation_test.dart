import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cuanly/core/app_colors.dart';
import 'package:cuanly/screens/splash/splash_screen.dart';
import 'package:cuanly/widgets/cuanly_logo.dart';

/// Quadrant colors painted by [CuanlyLogo] (top-left, top-right, bottom-left,
/// bottom-right).
double _shardOpacity(WidgetTester tester, Color color) {
  final shards = tester
      .widgetList<Opacity>(
        find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Opacity &&
                find
                    .descendant(
                      of: find.byWidget(w),
                      matching: find.byWidgetPredicate(
                        (c) =>
                            c is Container &&
                            c.decoration is BoxDecoration &&
                            (c.decoration! as BoxDecoration).color == color,
                      ),
                    )
                    .evaluate()
                    .isNotEmpty,
          ),
        ),
      )
      .toList();
  if (shards.isEmpty) return 0.0;
  return shards.first.opacity;
}

/// The colored quadrant tiles, present only while the shard animation runs.
Finder _shardTiles() => find.descendant(
  of: find.byType(SplashScreen),
  matching: find.byWidgetPredicate(
    (w) => w is Container && w.constraints?.maxWidth == 51,
  ),
);

/// Opacity of the stage-2 fade that wraps [CuanlyLogo]. Scoped to the
/// ancestor chain so the Navigator page-transition fades are ignored.
double _logoOpacity(WidgetTester tester) {
  final fades = tester.widgetList<FadeTransition>(
    find.ancestor(
      of: find.byType(CuanlyLogo),
      matching: find.byType(FadeTransition),
    ),
  );
  return fades.first.opacity.value;
}

/// Average offset of all four shards from the shard stack center. Shrinks
/// monotonically from the spread start to zero as the pieces converge.
double _shardSpread(WidgetTester tester) {
  final translates = tester
      .widgetList<Transform>(
        find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Transform &&
                find
                    .descendant(
                      of: find.byWidget(w),
                      matching: find.byWidgetPredicate(
                        (c) => c is Container && c.constraints?.maxWidth == 51,
                      ),
                    )
                    .evaluate()
                    .isNotEmpty,
          ),
        ),
      )
      .toList();
  expect(translates, hasLength(4), reason: 'expected exactly four shards');

  var sum = 0.0;
  for (final t in translates) {
    final m = t.transform;
    sum += m.getTranslation().x.abs() + m.getTranslation().y.abs();
  }
  return sum / translates.length;
}

Future<void> _pumpSplash(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
  // First frame only: the entrance animation has not advanced yet.
  await tester.pump();
}

/// Flush the 4s bootstrap timer so the test can end cleanly.
Future<void> _drainBootstrap(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('four quadrant shards start spread out and fully transparent', (
    tester,
  ) async {
    await _pumpSplash(tester);

    expect(_shardSpread(tester), closeTo(92.0, 0.5));
    for (final color in const [
      AppColors.navy,
      AppColors.primary,
      AppColors.teal,
      AppColors.tealDark,
    ]) {
      expect(_shardOpacity(tester, color), 0.0);
    }
    expect(_logoOpacity(tester), 0.0);

    await _drainBootstrap(tester);
  });

  testWidgets('shards converge monotonically and fade in then out', (
    tester,
  ) async {
    await _pumpSplash(tester);

    var previousSpread = double.infinity;
    var previousOpacity = -1.0;

    // Stage 1 runs over the first ~1000ms of the 4000ms entrance.
    for (var ms = 100; ms <= 1050; ms += 100) {
      await tester.pump(const Duration(milliseconds: 100));

      final spread = _shardSpread(tester);
      expect(
        spread,
        lessThanOrEqualTo(previousSpread + 0.001),
        reason: 'shards must never move back outward at ${ms}ms',
      );
      previousSpread = spread;

      final opacity = _shardOpacity(tester, AppColors.primary);
      if (ms <= 700) {
        expect(
          opacity,
          greaterThanOrEqualTo(previousOpacity - 0.001),
          reason: 'shards must fade in without flicker at ${ms}ms',
        );
        previousOpacity = opacity;
      }
    }

    expect(previousSpread, lessThan(2.0), reason: 'shards must reach center');
    // Fully converged and faded out; the current UI removes the shards.
    await tester.pump(const Duration(milliseconds: 700));
    expect(_shardTiles(), findsNothing);
    expect(_shardOpacity(tester, AppColors.primary), 0.0);

    await _drainBootstrap(tester);
  });

  testWidgets('handoff to the unified logo is cross-faded, never a gap', (
    tester,
  ) async {
    await _pumpSplash(tester);

    // Advance to the start of the hand-off window before sampling.
    await tester.pump(const Duration(milliseconds: 850));

    // Sample the hand-off window; combined coverage must stay continuous.
    for (var ms = 850; ms <= 1650; ms += 50) {
      await tester.pump(Duration(milliseconds: 50));

      final shard = _shardOpacity(tester, AppColors.primary);
      final logo = _logoOpacity(tester);
      expect(
        shard + logo,
        greaterThan(0.45),
        reason:
            "emblem must never blink empty at ${ms}ms "
            "(shard=$shard logo=$logo)",
      );
    }

    await tester.pump(const Duration(milliseconds: 400));
    expect(_logoOpacity(tester), 1.0);

    await _drainBootstrap(tester);
  });

  testWidgets('entrance settles by ~4000ms and holds until navigation', (
    tester,
  ) async {
    await _pumpSplash(tester);

    await tester.pump(const Duration(milliseconds: 3950));
    expect(_logoOpacity(tester), 1.0);
    expect(_shardTiles(), findsNothing);
    expect(find.text('Cuanly'), findsOneWidget);
    expect(find.text('Catat untung, tanpa ribet'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // The 4s bootstrap minimum has elapsed, so the splash hands off.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);

    await _drainBootstrap(tester);
  });
}
