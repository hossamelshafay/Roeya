import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roeya/core/theme/app_theme.dart';
import 'package:roeya/core/widgets/studio_skeleton.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('skeleton primitives preserve dimensions in both themes', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forLocale(brightness),
          home: StudioSkeletonScope(
            child: Scaffold(
              body: SkeletonShimmer(
                child: Row(
                  children: [
                    SkeletonAvatar(size: 42),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonText(height: 15, lines: 2)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getSize(find.byType(SkeletonAvatar)), const Size(42, 42));
      expect(find.byType(SkeletonBox), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('reduced motion renders a stable skeleton without ticking', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const StudioSkeletonScope(
            child: Scaffold(
              body: SkeletonShimmer(
                child: SkeletonImage(width: 180, height: 110),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getSize(find.byType(SkeletonImage)), const Size(180, 110));
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton composition respects RTL layout constraints', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StudioSkeletonScope(
          child: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.all(24),
                child: SkeletonShimmer(
                  child: SkeletonList(
                    itemCount: 2,
                    itemBuilder: (_, _) => SkeletonCard(
                      child: Row(
                        children: [
                          const SkeletonAvatar(size: 40),
                          const SizedBox(width: 12),
                          const Expanded(child: SkeletonText(lines: 2)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared shimmer stops when the loading subtree is removed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const StudioSkeletonScope(
          child: Scaffold(
            body: SkeletonShimmer(child: SkeletonBox(height: 24)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const StudioSkeletonScope(child: Scaffold(body: Text('Ready'))),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Ready'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
