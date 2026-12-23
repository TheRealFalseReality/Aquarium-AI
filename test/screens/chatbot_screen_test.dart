import 'package:fish_ai/screens/chatbot_screen.dart';
import 'package:fish_ai/l10n/app_localizations.dart';
import 'package:fish_ai/providers/purchase_provider.dart';
import 'package:fish_ai/providers/model_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpChatbot(WidgetTester tester, {String? initialPrompt}) async {
  final container = ProviderContainer(
    overrides: [
      purchaseProvider.overrideWith(
        (ref) => PurchaseNotifier.test(const PurchaseState(adsRemoved: true)),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(modelProvider);
  await tester.pump();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatbotScreen(initialPrompt: initialPrompt),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ChatbotScreen UI Test', (WidgetTester tester) async {
    await pumpChatbot(tester);

    // Verify that the initial welcome message is displayed.
    expect(find.textContaining('Welcome to Aquarium AI!'), findsOneWidget);

    // Verify the main interface elements are present
    expect(find.byType(TextField), findsOneWidget); // Message input field
  });

  testWidgets('ChatbotScreen suggestion menu test', (WidgetTester tester) async {
    await pumpChatbot(tester);

    // Tap on the 'Aquarium Questions' button and verify that the suggestion chips appear.
    await tester.tap(find.byTooltip('Aquarium'));
    await tester.pumpAndSettle();
    expect(find.text('How do I cycle my aquarium?'), findsOneWidget);
    expect(find.text('What are the best beginner fish?'), findsOneWidget);
    expect(find.text('How often should I change water?'), findsOneWidget);
  });

  testWidgets('ChatbotScreen AI Tools menu test', (WidgetTester tester) async {
    await pumpChatbot(tester);

    // Should show AI tools options
    expect(find.text('Water Analysis'), findsOneWidget);
    expect(find.text('Photo Analyzer'), findsOneWidget);
    expect(find.text('Automation Script'), findsOneWidget);
  });

  testWidgets('ChatbotScreen message input test', (WidgetTester tester) async {
    await pumpChatbot(tester);

    // Find the text input field and enter a message
    final messageField = find.byType(TextField);
    expect(messageField, findsOneWidget);

    await tester.enterText(messageField, 'Test message');
    expect(find.text('Test message'), findsOneWidget);
  });

  testWidgets('prefilled prompt remains editable and is not sent', (
    tester,
  ) async {
    await pumpChatbot(tester, initialPrompt: '  My aquarium  ');
    final messageField = find.byType(TextField);
    expect(
      tester.widget<TextField>(messageField).controller!.text,
      'My aquarium',
    );
    expect(find.text('My aquarium'), findsOneWidget);
    await tester.enterText(messageField, 'Edited question');
    expect(find.text('Edited question'), findsOneWidget);
    expect(find.byType(MessageBubble), findsOneWidget);
  });

  testWidgets('composer and suggestions fit a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpChatbot(tester);
    await tester.tap(find.byTooltip('Aquarium'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('How do I cycle my aquarium?'), findsOneWidget);
  });

  testWidgets('multiline composer fits above the keyboard', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await pumpChatbot(tester);
    await tester.tap(find.byTooltip('Aquarium'));
    await tester.pumpAndSettle();

    final messageField = find.byType(TextField);
    await tester.showKeyboard(messageField);
    tester.view.viewInsets = const FakeViewPadding(bottom: 360);
    await tester.enterText(
      messageField,
      'One\nTwo\nThree\nFour\nFive\nSix\nSeven\nEight',
    );
    await tester.pumpAndSettle();

    final send = find.byIcon(Icons.send_rounded);
    expect(tester.takeException(), isNull);
    expect(send.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(send).dy, lessThanOrEqualTo(280));
    expect(tester.getBottomLeft(messageField).dy, lessThanOrEqualTo(280));
    expect(
      tester.widget<TextField>(messageField).controller!.text,
      contains('Eight'),
    );
  });
}
