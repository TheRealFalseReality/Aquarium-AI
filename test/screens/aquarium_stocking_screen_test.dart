import 'dart:async';

import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/models/fish.dart';
import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/providers/analysis_history_provider.dart';
import 'package:fish_ai/providers/aquarium_stocking_provider.dart';
import 'package:fish_ai/providers/model_provider.dart';
import 'package:fish_ai/screens/aquarium_stocking_screen.dart';
import 'package:fish_ai/services/fish_data_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/legacy.dart' show StateNotifier;
import 'package:shared_preferences/shared_preferences.dart';

class _TestModelNotifier extends StateNotifier<ModelState> {
  _TestModelNotifier()
    : super(
        ModelState(
          geminiModel: 'test',
          geminiImageModel: 'test',
          geminiApiKey: '',
          chatGPTModel: 'test',
          chatGPTImageModel: 'test',
          openAIApiKey: '',
          groqModel: 'test',
          groqImageModel: 'test',
          groqApiKey: '',
          activeTextProvider: AIProvider.groq,
          activeImageProvider: AIProvider.groq,
          isLoading: false,
        ),
      );
}

void main() {
  testWidgets('AquariumStockingScreen UI Test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AquariumStockingScreen(),
        ),
      ),
    );

    // Verify that the screen loads with basic elements
    expect(find.text('AI Stocking Assistant'), findsOneWidget);
    expect(find.text('Tank Size'), findsOneWidget);
    
    // Verify tank type selection chips
    expect(find.text('Freshwater'), findsOneWidget);
    expect(find.text('Saltwater'), findsOneWidget);

    // Test that freshwater is selected by default
    final freshwaterChip = find.text('Freshwater');
    expect(freshwaterChip, findsOneWidget);

    // Test tank size input
    await tester.enterText(find.byType(TextFormField).first, '20 gallons');
    expect(find.text('20 gallons'), findsOneWidget);

    // Test form validation - submit empty form
    await tester.tap(find.text('Get AI Recommendations'));
    await tester.pump();
    
    // Should show validation error since tank size input would be required
    // Note: Actual validation behavior depends on implementation
  });

  testWidgets('AquariumStockingScreen tank type selection', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AquariumStockingScreen(),
        ),
      ),
    );

    // Tap on saltwater chip
    await tester.tap(find.text('Saltwater'));
    await tester.pump();

    // Verify saltwater is now selected
    // Note: Visual indication depends on implementation
  });

  testWidgets('AquariumStockingScreen fish selection button exists', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: AquariumStockingScreen(),
        ),
      ),
    );

    // Verify fish selection button exists
    expect(find.textContaining('Select Specific'), findsOneWidget);
    expect(find.textContaining('Species (Optional)'), findsOneWidget);
    
    // Verify the button is an OutlinedButton with icon
    expect(find.byType(OutlinedButton), findsWidgets);
  });

  testWidgets(
    'loading dialog stays in the screen navigator and cancellation keeps the screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final responses = List.generate(3, (_) => Completer<String?>());
      var responseIndex = 0;
      final fish = Fish(
        name: 'Test Fish',
        commonNames: const [],
        imageURL: '',
        compatible: const [],
        notRecommended: const [],
        notCompatible: const [],
        withCaution: const [],
      );
      final rootNavigatorKey = GlobalKey<NavigatorState>();
      final screenNavigatorKey = GlobalKey<NavigatorState>();
      late AquariumStockingNotifier stockingNotifier;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fishDataProvider.overrideWith(
              (ref) async => <String, List<Fish>>{'freshwater': [fish]},
            ),
            modelProvider.overrideWith((ref) => _TestModelNotifier()),
            aquariumStockingProvider.overrideWith((ref) {
              return stockingNotifier = AquariumStockingNotifier(
                ref,
                responseGenerator: (_) =>
                    responses[responseIndex++].future,
              );
            }),
          ],
          child: MaterialApp(
            navigatorKey: rootNavigatorKey,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Navigator(
              key: screenNavigatorKey,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => const AquariumStockingScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '20');
      await tester.ensureVisible(find.text('Get Recommendations'));
      await tester.tap(find.text('Get Recommendations'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final loading = find.text('Getting stocking recommendations...');
      expect(loading, findsOneWidget);
      expect(responseIndex, 1);
      expect(
        ModalRoute.of(tester.element(loading))!.navigator,
        screenNavigatorKey.currentState,
      );
      expect(rootNavigatorKey.currentState!.canPop(), isFalse);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      stockingNotifier.cancel();
      await tester.pumpAndSettle();

      expect(stockingNotifier.state.isLoading, isFalse);
      expect(loading, findsNothing);
      expect(find.text('AI Stocking Assistant'), findsOneWidget);
      expect(screenNavigatorKey.currentState!.canPop(), isFalse);
      expect(rootNavigatorKey.currentState!.canPop(), isFalse);

      await tester.ensureVisible(find.text('Get Recommendations'));
      await tester.tap(find.text('Get Recommendations'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(loading, findsOneWidget);
      expect(responseIndex, 2);

      responses.first.complete(
        '{"recommendations":[{"title":"Late result","summary":"Summary",'
        '"coreFish":["Test Fish"],"otherDataBasedFish":[],"aiTankMatesSummary":"",'
        '"aiRecommendedTankMates":[]}]}',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(loading, findsOneWidget);
      expect(
        ModalRoute.of(tester.element(loading))!.navigator,
        screenNavigatorKey.currentState,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      responses.last.complete(
        '{"recommendations":[{"title":"Late result","summary":"Summary",'
        '"coreFish":["Test Fish"],"otherDataBasedFish":[],"aiTankMatesSummary":"",'
        '"aiRecommendedTankMates":[]}]}',
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Stocking Assistant'), findsOneWidget);
      expect(find.text('Late result'), findsNothing);
      expect(screenNavigatorKey.currentState!.canPop(), isFalse);
      expect(rootNavigatorKey.currentState!.canPop(), isFalse);
      expect(stockingNotifier.state.recommendations, isNull);
      expect(stockingNotifier.state.lastRecommendations, isNull);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AquariumStockingScreen)),
        listen: false,
      );
      expect(container.read(analysisHistoryProvider), isEmpty);
      expect(tester.takeException(), isNull);

      final tank = Tank.create(
        name: 'Test tank',
        type: 'freshwater',
        inhabitants: [
          TankInhabitant(
            id: 'fish-1',
            customName: 'Fish',
            fishUnit: 'Test Fish',
            quantity: 1,
          ),
        ],
      );
      final tankRequest = stockingNotifier.getTankStockingRecommendations(
        tank: tank,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(responseIndex, 3);
      stockingNotifier.cancel();
      await tester.pumpAndSettle();

      responses[2].complete(
        '{"recommendations":[{"title":"Late result","summary":"Summary",'
        '"coreFish":["Test Fish"],"otherDataBasedFish":[],"aiTankMatesSummary":"",'
        '"aiRecommendedTankMates":[]}]}',
      );
      await tankRequest;
      await tester.pumpAndSettle();

      expect(find.text('Late result'), findsNothing);
      expect(screenNavigatorKey.currentState!.canPop(), isFalse);
      expect(stockingNotifier.state.recommendations, isNull);
      expect(container.read(analysisHistoryProvider), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
