import 'dart:async';

import 'package:fish_ai/providers/navigation_preferences_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const selection = [
  AppDestination.settings,
  AppDestination.information,
  AppDestination.notifications,
  AppDestination.calculators,
  AppDestination.history,
];

class FailingPreferences implements SharedPreferences {
  @override
  bool? getBool(String key) => null;

  @override
  List<String>? getStringList(String key) =>
      selection.map((destination) => destination.name).toList();

  @override
  Future<bool> setStringList(String key, List<String> value) async => false;

  @override
  Future<bool> setBool(String key, bool value) async => false;

  @override
  Future<bool> remove(String key) async => throw StateError('remove failed');

  @override
  Future<void> reload() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults place Tanks in the center and Settings on the right', () {
    final defaults = defaultDestinations();
    expect(defaults, [
      AppDestination.home,
      AppDestination.tools,
      AppDestination.tanks,
      AppDestination.community,
      AppDestination.settings,
    ]);
    expect(defaults.toSet(), hasLength(5));
  });

  test(
    'saves stable IDs, reloads them, and keeps custom selection fixed',
    () async {
      final first = ProviderContainer();
      final notifier = first.read(navigationPreferencesProvider.notifier);
      expect(first.read(navigationPreferencesProvider).isLoading, isTrue);
      await notifier.initialized;
      expect(
        first.read(navigationPreferencesProvider).customDestinations,
        isNull,
      );

      final input = List<AppDestination>.of(selection);
      expect(await notifier.save(input), isTrue);
      input[0] = AppDestination.home;
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList(navigationDestinationsKey),
        selection.map((destination) => destination.name).toList(),
      );
      expect(
        first.read(navigationPreferencesProvider).customDestinations,
        selection,
      );
      expect(
        () => first
            .read(navigationPreferencesProvider)
            .customDestinations!
            .clear(),
        throwsUnsupportedError,
      );
      first.dispose();

      final second = ProviderContainer();
      final restored = second.read(navigationPreferencesProvider.notifier);
      await restored.initialized;
      expect(
        second.read(navigationPreferencesProvider).customDestinations,
        selection,
      );
      second.dispose();
    },
  );

  test(
    'chat shortcut dismissal persists and can be restored independently',
    () async {
      final first = NavigationPreferencesNotifier();
      await first.initialized;
      expect(first.debugState.showChatAssistant, isTrue);
      expect(await first.setChatAssistantVisible(false), isTrue);
      expect(await first.save(selection), isTrue);
      expect(first.debugState.showChatAssistant, isFalse);
      first.dispose();

      final restored = NavigationPreferencesNotifier();
      await restored.initialized;
      expect(restored.debugState.showChatAssistant, isFalse);
      expect(restored.debugState.customDestinations, selection);
      expect(await restored.reset(), isTrue);
      expect(restored.debugState.showChatAssistant, isFalse);
      expect(await restored.setChatAssistantVisible(true), isTrue);
      expect(
        (await SharedPreferences.getInstance()).getBool(showChatAssistantKey),
        isTrue,
      );
      restored.dispose();
    },
  );

  test(
    'rejects incorrect lengths and duplicates without changing selection',
    () async {
      final container = ProviderContainer();
      final notifier = container.read(navigationPreferencesProvider.notifier);
      await notifier.initialized;
      expect(await notifier.save(selection), isTrue);
      for (final invalid in [
        selection.sublist(0, 4),
        [...selection, AppDestination.home],
        [...selection.sublist(0, 4), selection.first],
      ]) {
        expect(await notifier.save(invalid), isFalse);
        expect(container.read(navigationPreferencesProvider).error, isNotNull);
        expect(
          container.read(navigationPreferencesProvider).customDestinations,
          selection,
        );
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getStringList(navigationDestinationsKey),
          selection.map((e) => e.name).toList(),
        );
      }
      expect(await notifier.save(selection), isTrue);
      expect(container.read(navigationPreferencesProvider).error, isNull);
      container.dispose();
    },
  );

  test(
    'rejects unknown, duplicate, short and wrongly typed stored values',
    () async {
      for (final value in <Object>[
        ['settings', 'information', 'notifications', 'calculators', 'unknown'],
        ['settings', 'information', 'notifications', 'calculators', 'settings'],
        ['settings'],
        'settings',
        ['settings', 'information', 'notifications', 'calculators', 1],
      ]) {
        SharedPreferences.setMockInitialValues({
          navigationDestinationsKey: value,
        });
        final container = ProviderContainer();
        final notifier = container.read(navigationPreferencesProvider.notifier);
        await notifier.initialized;
        final state = container.read(navigationPreferencesProvider);
        expect(state.isLoading, isFalse);
        expect(state.error, isNotNull, reason: '$value');
        expect(state.customDestinations, isNull);
        container.dispose();
      }
    },
  );

  test(
    'reset removes the persisted selection and returns to adaptive defaults',
    () async {
      final container = ProviderContainer();
      final notifier = container.read(navigationPreferencesProvider.notifier);
      await notifier.initialized;
      expect(await notifier.save(selection), isTrue);
      expect(await notifier.reset(), isTrue);
      final state = container.read(navigationPreferencesProvider);
      expect(state.customDestinations, isNull);
      expect(state.error, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(navigationDestinationsKey), isFalse);
      container.dispose();

      final restarted = ProviderContainer();
      await restarted.read(navigationPreferencesProvider.notifier).initialized;
      expect(
        restarted.read(navigationPreferencesProvider).customDestinations,
        isNull,
      );
      restarted.dispose();
    },
  );

  test(
    'load and write failures surface errors and preserve the selection',
    () async {
      final loadFailure = NavigationPreferencesNotifier(
        preferencesLoader: () async => throw StateError('load failed'),
      );
      await loadFailure.initialized;
      expect(loadFailure.debugState.isLoading, isFalse);
      expect(loadFailure.debugState.customDestinations, isNull);
      expect(loadFailure.debugState.error, contains('load failed'));
      loadFailure.dispose();

      final notifier = NavigationPreferencesNotifier(
        preferencesLoader: () async => FailingPreferences(),
      );
      await notifier.initialized;
      expect(notifier.debugState.customDestinations, selection);
      expect(await notifier.save(defaultDestinations()), isFalse);
      expect(notifier.debugState.customDestinations, selection);
      expect(notifier.debugState.error, isNotNull);
      expect(await notifier.reset(), isFalse);
      expect(notifier.debugState.customDestinations, selection);
      expect(notifier.debugState.error, contains('remove failed'));
      expect(await notifier.setChatAssistantVisible(false), isFalse);
      expect(notifier.debugState.showChatAssistant, isTrue);
      expect(notifier.debugState.customDestinations, selection);
      expect(notifier.debugState.error, contains('chat shortcut'));
      notifier.dispose();
    },
  );

  test(
    'operations wait for initial load and execute in invocation order',
    () async {
      final gate = Completer<SharedPreferences>();
      final prefs = await SharedPreferences.getInstance();
      final notifier = NavigationPreferencesNotifier(
        preferencesLoader: () => gate.future,
      );
      final saving = notifier.save(selection);
      final resetting = notifier.reset();
      gate.complete(prefs);
      expect(await saving, isTrue);
      expect(await resetting, isTrue);
      expect(notifier.debugState.customDestinations, isNull);
      expect(prefs.containsKey(navigationDestinationsKey), isFalse);
      notifier.dispose();
    },
  );
}
