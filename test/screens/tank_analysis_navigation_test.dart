import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/models/compatibility_report.dart';
import 'package:fish_ai/models/fish.dart';
import 'package:fish_ai/models/stocking_recommendation.dart';
import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/providers/aquarium_stocking_provider.dart';
import 'package:fish_ai/providers/fish_compatibility_provider.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/screens/tank_management_screen.dart';
import 'package:fish_ai/screens/tank_stocking_report_screen.dart';
import 'package:fish_ai/services/fish_data_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StockingNotifier extends AquariumStockingNotifier {
  _StockingNotifier(super.ref);

  @override
  Future<void> getTankStockingRecommendations({
    required Tank tank,
    String additionalNotes = '',
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearRecommendation: true,
    );
  }

  void succeed() {
    state = state.copyWith(
      isLoading: false,
      recommendations: [
        StockingRecommendation.fromJson({'title': 'Result'}),
      ],
    );
  }

  void fail() {
    state = state.copyWith(isLoading: false, error: 'Stocking failed');
  }
}

class _CompatibilityNotifier extends FishCompatibilityNotifier {
  @override
  Future<void> getCompatibilityReport(
    String category, {
    String? additionalNotes,
    Map<String, List<String>>? selectedSpecies,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearReport: true,
      clearError: true,
    );
  }

  void succeed() {
    state = state.copyWith(
      isLoading: false,
      report: CompatibilityReport.fromJson({'harmonyLabel': 'Result'}),
    );
  }

  void fail() {
    state = state.copyWith(isLoading: false, error: 'Compatibility failed');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/firebase_analytics'),
          (call) async => null,
        );
  });

  for (final compatibility in [false, true]) {
    for (final outcome in ['success', 'error', 'cancel']) {
      testWidgets(
        '${compatibility ? 'Compatibility' : 'Stocking'} $outcome stays in the tank navigator',
        (tester) async {
          final tank = Tank.create(
            name: 'Test tank',
            type: 'freshwater',
            inhabitants: [
              TankInhabitant(
                id: 'fish-1',
                customName: 'Fish',
                fishUnit: 'Fish',
                quantity: 1,
              ),
            ],
          );
          SharedPreferences.setMockInitialValues({
            'user_tanks': jsonEncode([tank.toJson()]),
            'tank_sort_filter_attention_shown': true,
          });
          tester.view.physicalSize = const Size(800, 1200);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final rootKey = GlobalKey<NavigatorState>();
          final tankKey = GlobalKey<NavigatorState>();
          late _StockingNotifier stocking;
          late _CompatibilityNotifier compatibilityNotifier;
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                fishDataProvider.overrideWith(
                  (ref) async => <String, List<Fish>>{'freshwater': []},
                ),
                aquariumStockingProvider.overrideWith((ref) {
                  return stocking = _StockingNotifier(ref);
                }),
                fishCompatibilityProvider.overrideWith(() {
                  return compatibilityNotifier = _CompatibilityNotifier();
                }),
                purchaseProvider.overrideWith(
                  (ref) => PurchaseNotifier.test(
                    const PurchaseState(adsRemoved: true, isLoading: false),
                  ),
                ),
              ],
              child: MaterialApp(
                navigatorKey: rootKey,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Navigator(
                  key: tankKey,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => const TankManagementScreen(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final action = find.text(
            compatibility ? 'Compatibility Analysis' : 'Get Stocking Ideas',
          );
          await tester.ensureVisible(action);
          await tester.tap(action);
          await tester.pumpAndSettle();
          final options = find.text(
            compatibility
                ? 'AI Compatibility Analysis Options'
                : 'AI Stocking Recommendation Options',
          );
          expect(options, findsOneWidget);
          expect(
            ModalRoute.of(tester.element(options))!.navigator,
            tankKey.currentState,
          );
          expect(rootKey.currentState!.canPop(), isFalse);

          await tester.tap(
            find.text(
              compatibility ? 'Analyze Compatibility' : 'Get Recommendations',
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          final loading = find.text(
            compatibility
                ? 'Analyzing Tank Compatibility...'
                : 'Getting stocking recommendations...',
          );
          expect(loading, findsOneWidget);
          expect(
            ModalRoute.of(tester.element(loading))!.navigator,
            tankKey.currentState,
          );
          expect(rootKey.currentState!.canPop(), isFalse);

          if (outcome == 'cancel') {
            await tester.tap(find.text('Cancel'));
            await tester.pumpAndSettle();
            if (compatibility) {
              compatibilityNotifier.succeed();
            } else {
              stocking.succeed();
            }
          } else if (outcome == 'error') {
            if (compatibility) {
              compatibilityNotifier.fail();
            } else {
              stocking.fail();
            }
          } else if (compatibility) {
            compatibilityNotifier.succeed();
          } else {
            stocking.succeed();
          }
          await tester.pumpAndSettle();

          expect(loading, findsNothing);
          expect(rootKey.currentState!.canPop(), isFalse);
          if (outcome == 'success') {
            final result = compatibility
                ? find.text('Compatibility Report')
                : find.byType(TankStockingReportScreen);
            expect(result, findsOneWidget);
            expect(
              ModalRoute.of(tester.element(result))!.navigator,
              tankKey.currentState,
            );
          } else {
            expect(find.byType(TankManagementScreen), findsOneWidget);
            expect(tankKey.currentState!.canPop(), isFalse);
            if (outcome == 'error') {
              expect(
                find.text(
                  compatibility
                      ? 'Compatibility failed'
                      : 'Error: Stocking failed',
                ),
                findsOneWidget,
              );
              await tester.pump(const Duration(seconds: 5));
            }
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
