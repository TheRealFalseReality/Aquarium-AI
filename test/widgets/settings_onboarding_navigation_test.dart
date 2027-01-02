import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/main_layout.dart';
import 'package:fish_ai/providers/navigation_preferences_provider.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/providers/tank_provider.dart';
import 'package:fish_ai/screens/settings_screen.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestTankNotifier extends TankNotifier {
  _TestTankNotifier(super.ref);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'revisiting onboarding from Settings uses root navigation and reapplies startup destination',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        startupDestinationKey: 'community',
        navigationDestinationsKey: [
          'home',
          'tools',
          'community',
          'tanks',
          'settings',
        ],
      });
      final navigatorKey = GlobalKey<NavigatorState>();
      final observer = RootNavigationObserver();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tankProvider.overrideWith((ref) => _TestTankNotifier(ref)),
            purchaseProvider.overrideWith(
              (ref) => PurchaseNotifier.test(
                const PurchaseState(adsRemoved: true, isLoading: false),
              ),
            ),
          ],
          child: MaterialApp(
            navigatorKey: navigatorKey,
            navigatorObservers: [observer],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: const [Locale('en')],
            builder: (context, child) => MaterialUiCompatibilityBridge(
              child: AdaptiveNavigationShell(
                rootNavigator: child!,
                rootNavigatorKey: navigatorKey,
                rootObserver: observer,
              ),
            ),
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => switch (settings.name) {
                '/settings' => const SettingsScreen(),
                '/onboarding' => const MainLayout(
                  title: 'Onboarding',
                  child: Center(child: Text('Onboarding revisit')),
                ),
                _ => MainLayout(
                  title: settings.name ?? '/',
                  child: Center(child: Text('page ${settings.name}')),
                ),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('page /community'), findsOneWidget);

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Revisit Setup'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Revisit Setup'));
      await tester.pumpAndSettle();

      expect(find.text('Onboarding revisit'), findsOneWidget);
      expect(find.text('Tools'), findsNothing);
      expect(navigatorKey.currentState!.canPop(), isTrue);

      navigatorKey.currentState!.pushReplacementNamed('/');
      await tester.pumpAndSettle();

      expect(find.text('page /community'), findsOneWidget);
      expect(find.text('page /'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
