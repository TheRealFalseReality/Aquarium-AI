import 'dart:convert';

import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/main_layout.dart';
import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/providers/navigation_preferences_provider.dart';
import 'package:fish_ai/providers/tank_provider.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/screens/appearance_screen.dart';
import 'package:fish_ai/screens/welcome_screen.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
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

  Widget app(
    GlobalKey<NavigatorState> key,
    RootNavigationObserver observer, {
    Widget? rootPage,
  }) {
    return ProviderScope(
      overrides: [
        tankProvider.overrideWith((ref) => TestTankNotifier(ref)),
        purchaseProvider.overrideWith(
          (ref) => PurchaseNotifier.test(
            const PurchaseState(adsRemoved: true, isLoading: false),
          ),
        ),
      ],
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
          builder: (_) => settings.name == '/' && rootPage != null
              ? rootPage
              : settings.name == '/appearance'
              ? const AppearanceScreen()
              : MainLayout(
                  title: settings.name ?? '/',
                  child: SizedBox.expand(
                    key: const ValueKey('page-surface'),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text('page ${settings.name}'),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> openEditor(WidgetTester tester) async {
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Customize bottom navigation'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(AppearanceScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(find.byType(AppearanceScreen), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize bottom navigation'));
    await tester.pumpAndSettle();
  }

  testWidgets('floating bar highlights the selected tab at a narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('floating-navigation'));
    expect(tester.getRect(bar).left, greaterThan(0));
    expect(tester.getRect(bar).bottom, lessThan(740));
    expect(
      tester.getRect(find.byKey(const ValueKey('page-surface'))).bottom,
      lessThanOrEqualTo(tester.getRect(bar).top),
    );
    expect(
      tester.getCenter(find.text('Settings')).dx,
      greaterThan(tester.getCenter(find.text('Community')).dx),
    );
    expect(
      tester.getCenter(find.text('My Tanks')).dx,
      lessThan(tester.getCenter(find.text('Home')).dx),
    );
    expect(
      tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text('Home'),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.selected != null,
                  ),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );
    await tester.tap(find.text('My Tanks'));
    await tester.pumpAndSettle();
    expect(find.text('page /tank-management'), findsOneWidget);
    expect(
      tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text('My Tanks'),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        widget.properties.selected != null,
                  ),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved tank still opens Home with Tanks first', (tester) async {
    SharedPreferences.setMockInitialValues({
      'user_tanks': jsonEncode([
        Tank.create(name: 'Display', type: 'freshwater').toJson(),
      ]),
    });
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Home')).dx,
      greaterThan(tester.getCenter(find.text('My Tanks')).dx),
    );
    expect(find.bySemanticsLabel('Hide chat shortcut'), findsNothing);
  });

  testWidgets('startup setting persists a tool outside the navigation bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        GlobalKey<NavigatorState>(),
        RootNavigationObserver(),
        rootPage: const Scaffold(body: StartupDestinationSetting()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<AppDestination>));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tank Volume Calculator'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Tank Volume Calculator').last);
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString(startupDestinationKey),
      'tankVolume',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    expect(find.text('page /tank-volume'), findsOneWidget);
  });

  testWidgets(
    'banner remains above navigation across tabs and clears content',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      PackageInfo.setMockInitialValues(
        appName: 'Aquarium AI',
        packageName: 'fish_ai',
        version: '123.0',
        buildNumber: '1',
        buildSignature: '',
      );
      await tester.pumpWidget(
        app(
          GlobalKey<NavigatorState>(),
          RootNavigationObserver(),
          rootPage: Builder(
            builder: (context) => Scaffold(
              body: ListView(
                children: [
                  const SizedBox(height: 800),
                  TextButton(
                    key: const Key('last-control'),
                    onPressed: () {},
                    child: const Text('Last control'),
                  ),
                ],
              ),
              bottomNavigationBar: navigationClearanceBar(
                context,
                const SizedBox(height: 40, child: Text('Ad')),
              ),
              floatingActionButton: FloatingActionButton(
                onPressed: () {},
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final banner = find.byKey(const Key('changelog_banner_tap_area'));
      final bar = find.byKey(const ValueKey('floating-navigation'));
      expect(tester.getRect(find.byType(Scaffold)).bottom, 740);
      expect(tester.getRect(banner).bottom, lessThan(tester.getRect(bar).top));
      expect(
        tester.getRect(find.text('Ad')).bottom,
        lessThanOrEqualTo(tester.getRect(banner).top),
      );
      expect(
        tester.getRect(find.byType(FloatingActionButton)).bottom,
        lessThanOrEqualTo(tester.getRect(banner).top),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('last-control')),
        300,
      );
      expect(
        tester.getRect(find.byKey(const Key('last-control'))).bottom,
        lessThanOrEqualTo(tester.getRect(banner).top),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(bar, findsNothing);
      expect(banner, findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools').last);
      await tester.pumpAndSettle();
      expect(find.text('page /tools'), findsOneWidget);
      expect(banner, findsOneWidget);
      await tester.tap(find.byKey(const Key('changelog_banner_dismiss')));
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
    },
  );
  testWidgets('custom navigation does not change the default startup screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      navigationDestinationsKey: [
        'home',
        'tools',
        'community',
        'tanks',
        'settings',
      ],
    });
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
  });

  testWidgets('default positions stay fixed when tanks are added', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.text('page /')),
    );
    (container.read(tankProvider.notifier) as TestTankNotifier).setTanks([
      Tank.create(name: 'A', type: 'freshwater'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Home')).dx,
      greaterThan(tester.getCenter(find.text('My Tanks')).dx),
    );
  });

  testWidgets('disabled AI in the startup slot falls back to Home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'enableAI': false,
      startupDestinationKey: 'ai',
      navigationDestinationsKey: [
        'home',
        'tools',
        'ai',
        'community',
        'settings',
      ],
    });
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    expect(find.text('page /chatbot'), findsNothing);
  });

  testWidgets(
    'welcome branding remains visible without overflow on small screens',
    (tester) async {
      tester.view.physicalSize = const Size(280, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(padding: EdgeInsets.all(24), child: AnimatedHeader()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Aquarium\nAI'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keeps pages mounted and provides Settings when tabs change', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();

    expect(find.text('page /'), findsOneWidget);
    await tester.tap(find.text('Tools').last);
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<String> && widget.value == 'settings',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('page /settings'), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    await tester.tap(find.text('Tools').last);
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
    await tester.tap(find.text('Tools').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<String> && widget.value == 'settings',
      ),
    );
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
  });

  testWidgets('system back preserves directly pushed hidden root pages', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    key.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Direct root page')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<String> && widget.value == 'settings',
      ),
    );
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Direct root page'), findsOneWidget);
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
    expect(find.text('My Tanks'), findsOneWidget);
    await openEditor(tester);
    tester
        .widget<DropdownButtonFormField<AppDestination>>(
          find.byType(DropdownButtonFormField<AppDestination>).at(2),
        )
        .onChanged!(AppDestination.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppearanceScreen)),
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

    // Appearance remains open after saving.
    await tester.tap(find.text('Customize bottom navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset to default'));
    await tester.pumpAndSettle();
    expect(
      container.read(navigationPreferencesProvider).customDestinations,
      isNull,
    );
    expect(find.text('My Tanks'), findsOneWidget);
  });

  testWidgets('customization returns to the originating tab', (tester) async {
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools').last);
    await tester.pumpAndSettle();
    await openEditor(tester);
    expect(find.text('Reset to default'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);
    await tester.tap(find.text('Customize bottom navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
  });

  testWidgets('choosing an existing destination swaps the shown slots', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(GlobalKey<NavigatorState>(), RootNavigationObserver()),
    );
    await tester.pumpAndSettle();
    await openEditor(tester);
    final fields = find.byType(DropdownButtonFormField<AppDestination>);
    tester
        .widget<DropdownButtonFormField<AppDestination>>(fields.at(2))
        .onChanged!(AppDestination.community);
    await tester.pumpAndSettle();
    expect(
      tester.state<FormFieldState<AppDestination>>(fields.at(3)).value,
      AppDestination.home,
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
    expect(find.text('Tools'), findsNothing);
    key.currentState!.pushReplacementNamed('/');
    await tester.pumpAndSettle();
    expect(find.text('Tools'), findsOneWidget);
  });

  testWidgets(
    'onboarding completion opens the configured startup destination',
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
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(app(key, RootNavigationObserver()));
      key.currentState!.pushNamed('/onboarding');
      await tester.pumpAndSettle();
      expect(find.text('page /onboarding'), findsOneWidget);
      key.currentState!.pushReplacementNamed('/');
      await tester.pumpAndSettle();
      expect(find.text('page /community'), findsOneWidget);
    },
  );

  testWidgets('a modal blocks navigation until it closes', (tester) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      barrierDismissible: false,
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
    await tester.tap(find.text('Tools'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Dialog'), findsOneWidget);
    expect(find.text('page /tools'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
  });

  testWidgets('root deep links and dialogs become visible from another tab', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    key.currentState!.pushNamed('/notifications');
    await tester.pumpAndSettle();
    expect(find.text('page /notifications'), findsOneWidget);

    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (_) => const AlertDialog(title: Text('Root dialog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Root dialog'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
  });

  testWidgets('stacked root dialogs restore their originating tab', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (_) => const AlertDialog(title: Text('First dialog')),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (_) => const AlertDialog(title: Text('Second dialog')),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('First dialog'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page /tools'), findsOneWidget);
  });

  testWidgets('root page navigation supersedes a dialog origin', (tester) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(app(key, RootNavigationObserver()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    showDialog<void>(
      context: key.currentContext!,
      builder: (_) => const AlertDialog(title: Text('Root dialog')),
    );
    await tester.pumpAndSettle();
    key.currentState!.pushNamed('/notifications');
    await tester.pumpAndSettle();
    key.currentState!.pop();
    await tester.pumpAndSettle();
    key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('page /'), findsOneWidget);
    expect(find.text('page /tools'), findsNothing);
  });
}
