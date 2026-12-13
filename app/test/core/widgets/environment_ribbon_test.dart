import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma/core/widgets/layout/environment_ribbon.dart';

void main() {
  group('EnvironmentRibbon.labelFor', () {
    test('has no label in production', () {
      expect(EnvironmentRibbon.labelFor('production'), isNull);
      expect(EnvironmentRibbon.labelFor(' Production '), isNull);
    });

    test('names the local, test and staging environments', () {
      expect(EnvironmentRibbon.labelFor('local'), 'LOCAL');
      expect(EnvironmentRibbon.labelFor('test'), 'TEST');
      expect(EnvironmentRibbon.labelFor('staging'), 'STAGING');
    });

    test('treats a missing or unknown value as development', () {
      expect(EnvironmentRibbon.labelFor(''), 'DEV');
      expect(EnvironmentRibbon.labelFor('development'), 'DEV');
      expect(EnvironmentRibbon.labelFor('prod'), 'DEV');
    });
  });

  group('EnvironmentRibbon', () {
    testWidgets('shows a top-end ribbon over the app outside production',
        (tester) async {
      await tester.pumpWidget(
        const EnvironmentRibbon(
          environment: 'development',
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Text('content'),
          ),
        ),
      );

      final banner = tester.widget<Banner>(find.byType(Banner));
      expect(banner.message, 'DEV');
      expect(banner.location, BannerLocation.topEnd);
      expect(find.text('content'), findsOneWidget);
    });

    testWidgets('adds nothing in production', (tester) async {
      await tester.pumpWidget(
        const EnvironmentRibbon(
          environment: 'production',
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Text('content'),
          ),
        ),
      );

      expect(find.byType(Banner), findsNothing);
      expect(find.text('content'), findsOneWidget);
    });

    testWidgets('does not block taps under the ribbon', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        EnvironmentRibbon(
          environment: 'development',
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      final corner = tester.getTopRight(find.byType(Banner));
      await tester.tapAt(corner + const Offset(-20, 20));

      expect(taps, 1);
    });
  });
}
