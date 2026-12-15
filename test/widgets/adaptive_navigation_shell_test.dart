import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/main_layout.dart';
import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/providers/navigation_preferences_provider.dart';
import 'package:fish_ai/providers/tank_provider.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestTankNotifier extends TankNotifier {
  TestTankNotifier(super.ref);

  void setTanks(List<Tank> tanks) {
    state = state.copyWith(tanks: tanks, isLoading: false);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget app(GlobalKey<NavigatorState> key, RootNavigationObserver observer) {
    return ProviderScope(
      overrides: [tankProvider.overrideWith((ref) => TestTankNotifier(ref))],
      child: MaterialApp(
        navigatorKey: key,
        navigatorObservers: [observer],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('en')],
        builder: (context, child) => MaterialUiCompatibilityBridge(
          child: AdaptiveNavigationShell(
            rootNavigator: child!,
            rootNavigatorKey: key,
            rootObserver: observer,
          ),
        ),
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RootNavigationBackGuard(
            child: MainLayout(
              title: settings.name ?? '/',
              child: Text('page ${settings.name}'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('keeps pages mounted and provides Settings when tabs change', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();

    expect(find.text('page /'), findsOneWidget);
    await tester.tap(find.text('Tools & Resources').last);
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('page /settings'), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    await tester.tap(find.text('Tools & Resources').last);
    await tester.pumpAndSettle();
    expect(find.text('page /settings'), findsOneWidget);
  });

  testWidgets('shows a rail on wide layouts', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('system back pops the active tab rather than the hidden root', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools & Resources').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
  });

  testWidgets('custom center stays fixed as tanks change and reset adapts', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    expect(find.text('AI Chatbot'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize navigation'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byType(DropdownButtonFormField<AppDestination>).at(2),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.text('page /')),
    );
    expect(
      container.read(navigationPreferencesProvider).customDestinations![2],
      AppDestination.settings,
    );
    (container.read(tankProvider.notifier) as TestTankNotifier).setTanks([
      Tank.create(name: 'A', type: 'freshwater'),
    ]);
    await tester.pumpAndSettle();
    expect(
      container.read(navigationPreferencesProvider).customDestinations![2],
      AppDestination.settings,
    );

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset to adaptive default'));
    await tester.pumpAndSettle();
    expect(
      container.read(navigationPreferencesProvider).customDestinations,
      isNull,
    );
    expect(find.text('My Tanks'), findsOneWidget);
  });

  testWidgets('customization opens from a non-home tab', (tester) async {
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools & Resources').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize navigation'));
    await tester.pumpAndSettle();
    expect(find.text('Reset to adaptive default'), findsOneWidget);
  });

  testWidgets('choosing an existing destination swaps the shown slots', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize navigation'));
    await tester.pumpAndSettle();
    final fields = find.byType(DropdownButtonFormField<AppDestination>);
    tester
        .widget<DropdownButtonFormField<AppDestination>>(fields.at(2))
        .onChanged!(AppDestination.community);
    await tester.pumpAndSettle();
    expect(
      tester.state<FormFieldState<AppDestination>>(fields.at(3)).value,
      AppDestination.ai,
    );
    expect(
      tester.state<FormFieldState<AppDestination>>(fields.at(2)).value,
      AppDestination.community,
    );
  });

  testWidgets('onboarding hides navigation until it is dismissed', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    key.currentState!.pushNamed('/onboarding');
    await tester.pumpAndSettle();
    expect(find.text('page /onboarding'), findsOneWidget);
    expect(find.text('Tools & Resources'), findsNothing);
    key.currentState!.pushReplacementNamed('/');
    await tester.pumpAndSettle();
    expect(find.text('Tools & Resources'), findsOneWidget);
  });

  testWidgets('a modal blocks navigation until it closes', (tester) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (context) => AlertDialog(
        title: const Text('Dialog'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools & Resources'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Dialog'), findsOneWidget);
    expect(find.text('page /tools'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools & Resources'));
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
  });

  testWidgets('root deep links and dialogs become visible from another tab', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools & Resources'));
    await tester.pumpAndSettle();
    key.currentState!.pushNamed('/notifications');
    await tester.pumpAndSettle();
    expect(find.text('page /notifications'), findsOneWidget);

    await tester.tap(find.text('Tools & Resources'));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (_) => const AlertDialog(title: Text('Root dialog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Root dialog'), findsOneWidget);
  });
}
