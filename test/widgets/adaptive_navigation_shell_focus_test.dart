import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/providers/tank_provider.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FocusTestTankNotifier extends TankNotifier {
  _FocusTestTankNotifier(super.ref);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('inactive tabs cannot take focus and selected tabs regain it', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = RootNavigationObserver();
    final homeFocus = FocusNode(debugLabel: 'home input');
    final toolsFocus = FocusNode(debugLabel: 'tools input');
    addTearDown(homeFocus.dispose);
    addTearDown(toolsFocus.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tankProvider.overrideWith((ref) => _FocusTestTankNotifier(ref)),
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
            builder: (_) => Scaffold(
              body: TextField(
                focusNode: settings.name == '/' ? homeFocus : toolsFocus,
                autofocus: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(homeFocus.hasFocus, isTrue);

    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(toolsFocus.hasFocus, isTrue);
    expect(homeFocus.hasFocus, isFalse);
    homeFocus.requestFocus();
    await tester.pump();
    expect(homeFocus.hasFocus, isFalse);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(homeFocus.hasFocus, isTrue);
    toolsFocus.requestFocus();
    await tester.pump();
    expect(toolsFocus.hasFocus, isFalse);

    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(toolsFocus.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening a root dialog preserves its focused control', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = RootNavigationObserver();
    final dialogFocus = FocusNode(debugLabel: 'root dialog input');
    addTearDown(dialogFocus.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tankProvider.overrideWith((ref) => _FocusTestTankNotifier(ref)),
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
            builder: (_) => const Scaffold(body: Text('Root page')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();

    showDialog<void>(
      context: navigatorKey.currentContext!,
      builder: (context) => AlertDialog(
        title: const Text('Root dialog'),
        content: TextField(focusNode: dialogFocus, autofocus: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Root dialog'), findsOneWidget);
    expect(dialogFocus.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
  });
}
