import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/models/fish.dart';
import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/providers/navigation_preferences_provider.dart';
import 'package:fish_ai/screens/tank_details_screen.dart';
import 'package:fish_ai/services/fish_data_service.dart';
import 'package:fish_ai/widgets/adaptive_navigation_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Aquarium AI',
      packageName: 'fish_ai',
      version: '123.0',
      buildNumber: '1',
      buildSignature: '',
    );
    SharedPreferences.setMockInitialValues({
      'changelog_shown_version': '123.0',
      navigationDestinationsKey: [
        'tankVolume',
        'substrate',
        'home',
        'compatibilityBrowser',
        'stocking',
      ],
    });
  });

  Widget app(Widget page, {double scale = 1}) {
    final key = GlobalKey<NavigatorState>();
    final observer = RootNavigationObserver();
    return ProviderScope(
      overrides: [
        fishDataProvider.overrideWith(
          (ref) async => <String, List<Fish>>{'freshwater': []},
        ),
      ],
      child: MaterialApp(
        navigatorKey: key,
        navigatorObservers: [observer],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
          ),
          child: MaterialUiCompatibilityBridge(
            child: AdaptiveNavigationShell(
              rootNavigator: child!,
              rootNavigatorKey: key,
              rootObserver: observer,
            ),
          ),
        ),
        onGenerateRoute: (settings) =>
            MaterialPageRoute<void>(settings: settings, builder: (_) => page),
      ),
    );
  }

  testWidgets('large wrapped navigation labels reserve their actual height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final page = Builder(
      builder: (context) => Scaffold(
        body: const SizedBox.expand(key: Key('direct-body')),
        bottomNavigationBar: navigationClearanceBar(
          context,
          const SizedBox(height: 40, key: Key('direct-ad')),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
    await tester.pumpWidget(app(page));
    await tester.pumpAndSettle();
    final bar = find.byKey(const Key('floating-navigation'));
    final normalHeight = tester.getSize(bar).height;

    await tester.pumpWidget(app(page, scale: 2));
    await tester.pumpAndSettle();

    final label = find.text('Tank Volume Calculator');
    final labelText = tester.widget<Text>(label);
    expect(tester.getSize(bar).height, greaterThan(normalHeight));
    expect(
      tester.getSize(label).height,
      greaterThan(labelText.style!.fontSize! * 2),
    );
    expect(labelText.maxLines, isNull);
    expect(
      find.ancestor(of: label, matching: find.byType(FittedBox)),
      findsNothing,
    );
    expect(tester.getRect(find.byType(Scaffold)).bottom, 900);
    expect(
      tester.getRect(find.byKey(const Key('direct-ad'))).bottom,
      lessThanOrEqualTo(tester.getRect(bar).top),
    );
    expect(
      tester.getRect(find.byType(FloatingActionButton)).bottom,
      lessThanOrEqualTo(tester.getRect(bar).top),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tank details gradient extends behind reserved controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tank = Tank.create(name: 'Display', type: 'freshwater');
    await tester.pumpWidget(app(TankDetailsScreen(tank: tank)));
    await tester.pumpAndSettle();

    final gradient = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).gradient != null &&
          widget.child is Scaffold,
    );
    expect(gradient, findsOneWidget);
    expect(tester.getRect(gradient).bottom, 900);
    expect(
      tester.getRect(find.byType(FloatingActionButton).first).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('floating-navigation'))).top,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
