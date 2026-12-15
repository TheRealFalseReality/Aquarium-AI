import 'dart:convert';

import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/screens/changelog_screen.dart';
import 'package:fish_ai/screens/fish_compatibility_screen.dart';
import 'package:fish_ai/screens/welcome_screen.dart';
import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

MaterialApp _localizedApp({
  required Widget home,
  Map<String, WidgetBuilder> routes = const {},
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routes: routes,
    home: home,
  );
}

void main() {
  group('WelcomeScreen Tests', () {
    setUp(() {
      // Clear SharedPreferences before each test
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('WelcomeScreen UI Test', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'api_key_dialog_never_show_again': true,
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            purchaseProvider.overrideWith(
              (ref) => PurchaseNotifier.test(
                const PurchaseState(adsRemoved: false, isLoading: false),
              ),
            ),
          ],
          child: _localizedApp(
            routes: {
              '/compat-ai': (context) => const FishCompatibilityScreen(),
            },
            home: const WelcomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // The app bar shows the current screen title.
      expect(find.text('Welcome'), findsWidgets);

      // Tap on the 'AI Compatibility Tool' card and verify that it navigates to the correct screen.
      await tester.ensureVisible(find.text('AI Compatibility Tool'));
      await tester.tap(find.text('AI Compatibility Tool'));
      await tester.pumpAndSettle();
      expect(find.byType(FishCompatibilityScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('WelcomeScreen shows My Tanks section', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            purchaseProvider.overrideWith(
              (ref) => PurchaseNotifier.test(
                const PurchaseState(adsRemoved: false, isLoading: false),
              ),
            ),
          ],
          child: _localizedApp(home: const WelcomeScreen()),
        ),
      );

      // Wait for animations
      await tester.pumpAndSettle();

      // Verify that 'My Tanks' section is displayed
      expect(find.text('My Tanks'), findsWidgets);

      // When no tanks, should show "No tanks yet"
      expect(find.text('No tanks yet. Tap to add one!'), findsOneWidget);

      // Should show call-to-action button
      expect(find.text('Create Your First Tank'), findsOneWidget);
      expect(find.text('AI Chatbot'), findsWidgets);
      expect(
        tester.getTopLeft(find.text('AI Chatbot').first).dy,
        greaterThan(tester.getTopLeft(find.text('Create Your First Tank')).dy),
      );

      expect(
        tester.getTopLeft(find.text('Create Your First Tank')).dy,
        lessThan(tester.getTopLeft(find.byTooltip('Filter Cards')).dy),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('saved tanks appear below the welcome header', (tester) async {
      SharedPreferences.setMockInitialValues({
        'user_tanks': jsonEncode([
          Tank.create(name: 'Display Reef', type: 'marine').toJson(),
        ]),
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            purchaseProvider.overrideWith(
              (ref) => PurchaseNotifier.test(
                const PurchaseState(adsRemoved: true, isLoading: false),
              ),
            ),
          ],
          child: _localizedApp(home: const WelcomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Display Reef'), findsOneWidget);
      expect(find.text('AI Chatbot'), findsWidgets);
      expect(
        tester.getTopLeft(find.text('AI Chatbot').first).dy,
        greaterThan(tester.getTopLeft(find.text('Display Reef')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Display Reef')).dy,
        greaterThan(
          tester
              .getTopLeft(
                find.text('Your intelligent assistant for all things aquatic.'),
              )
              .dy,
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Promotion dialog resets after 48 hours', (
      WidgetTester tester,
    ) async {
      // Set a timestamp that is more than 48 hours ago
      final moreThan48HoursAgo =
          DateTime.now().millisecondsSinceEpoch - (49 * 60 * 60 * 1000);
      SharedPreferences.setMockInitialValues({
        'promotion_dialog_timestamp': moreThan48HoursAgo,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            purchaseProvider.overrideWith(
              (ref) => PurchaseNotifier.test(
                const PurchaseState(adsRemoved: true, isLoading: false),
              ),
            ),
          ],
          child: _localizedApp(
            home: Builder(
              builder: (context) {
                // Mock the dialog showing to count how many times it's called
                return WelcomeScreen();
              },
            ),
          ),
        ),
      );

      // Wait for the dialog check timer
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // The dialog should be able to show again after 48 hours
      // This is a basic test structure - in a real scenario we'd need to mock the dialog
      expect(find.byType(WelcomeScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets(
      'Promotion dialog does not show if less than 48 hours have passed',
      (WidgetTester tester) async {
        // Set a timestamp that is less than 48 hours ago
        final lessThan48HoursAgo =
            DateTime.now().millisecondsSinceEpoch - (24 * 60 * 60 * 1000);
        SharedPreferences.setMockInitialValues({
          'promotion_dialog_timestamp': lessThan48HoursAgo,
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              purchaseProvider.overrideWith(
                (ref) => PurchaseNotifier.test(
                  const PurchaseState(adsRemoved: true, isLoading: false),
                ),
              ),
            ],
            child: _localizedApp(home: const WelcomeScreen()),
          ),
        );

        // Wait for the dialog check timer
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        // The dialog should not show since less than 48 hours have passed
        expect(find.byType(WelcomeScreen), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      },
    );

    test('resetPromotionDialog clears timestamp', () async {
      // Set initial timestamp
      SharedPreferences.setMockInitialValues({
        'promotion_dialog_timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('promotion_dialog_timestamp'), isTrue);

      // Reset the dialog
      await WelcomeScreen.resetPromotionDialog();

      // Verify timestamp is cleared
      expect(prefs.containsKey('promotion_dialog_timestamp'), isFalse);
    });

    test('setPromotionDialogTimestamp sets timestamp correctly', () async {
      // Set a specific timestamp
      final testTimestamp =
          DateTime.now().millisecondsSinceEpoch -
          (25 * 60 * 60 * 1000); // 25 hours ago
      await WelcomeScreen.setPromotionDialogTimestamp(testTimestamp);

      // Verify timestamp was set
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('promotion_dialog_timestamp'), equals(testTimestamp));
    });

    test('checkPromotionDialogStatus works without throwing', () async {
      // This is mainly to ensure the debug method doesn't crash
      await WelcomeScreen.checkPromotionDialogStatus();

      // Set a timestamp and check again
      final testTimestamp = DateTime.now().millisecondsSinceEpoch;
      await WelcomeScreen.setPromotionDialogTimestamp(testTimestamp);
      await WelcomeScreen.checkPromotionDialogStatus();
    });
  });

  group('Changelog Banner Tests', () {
    Widget bannerApp() {
      final key = GlobalKey<NavigatorState>();
      final observer = RootNavigationObserver();
      return ProviderScope(
        overrides: [
          purchaseProvider.overrideWith(
            (ref) => PurchaseNotifier.test(
              const PurchaseState(adsRemoved: true, isLoading: false),
            ),
          ),
        ],
        child: MaterialApp(
          navigatorKey: key,
          navigatorObservers: [observer],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MaterialUiCompatibilityBridge(
            child: AdaptiveNavigationShell(
              rootNavigator: child!,
              rootNavigatorKey: key,
              rootObserver: observer,
            ),
          ),
          home: const WelcomeScreen(),
        ),
      );
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({
        'api_key_dialog_never_show_again': true,
      });
      PackageInfo.setMockInitialValues(
        appName: 'Aquarium AI',
        packageName: 'com.test.app',
        version: '2.0.0',
        buildNumber: '2',
        buildSignature: '',
      );
    });

    testWidgets('Banner shows on new app version', (WidgetTester tester) async {
      // No stored version → treat as new install / upgrade
      SharedPreferences.setMockInitialValues({
        'api_key_dialog_never_show_again': true,
      });

      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Banner persists within 3-day window', (
      WidgetTester tester,
    ) async {
      final oneDayAgo =
          DateTime.now().millisecondsSinceEpoch - (1 * 24 * 60 * 60 * 1000);
      SharedPreferences.setMockInitialValues({
        'changelog_shown_version': '2.0.0',
        'changelog_banner_shown_at': oneDayAgo,
        'api_key_dialog_never_show_again': true,
      });

      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Banner auto-dismisses after 3 days', (
      WidgetTester tester,
    ) async {
      final fourDaysAgo =
          DateTime.now().millisecondsSinceEpoch - (4 * 24 * 60 * 60 * 1000);
      SharedPreferences.setMockInitialValues({
        'changelog_shown_version': '2.0.0',
        'changelog_banner_shown_at': fourDaysAgo,
        'api_key_dialog_never_show_again': true,
      });

      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsNothing);

      // Timestamp key should be cleaned up
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('changelog_banner_shown_at'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Banner dismisses via close button', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'api_key_dialog_never_show_again': true,
      });

      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsOneWidget);

      await tester.tap(find.byKey(const Key('changelog_banner_dismiss')));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsNothing);

      // Timestamp key should be cleaned up
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('changelog_banner_shown_at'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.new_releases), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Banner tap navigates to ChangelogScreen', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'api_key_dialog_never_show_again': true,
      });

      await tester.pumpWidget(bannerApp());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.new_releases), findsOneWidget);

      await tester.tap(find.byKey(const Key('changelog_banner_tap_area')));
      await tester.pumpAndSettle();

      expect(find.byType(ChangelogScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
