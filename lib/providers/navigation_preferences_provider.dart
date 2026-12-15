import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppDestination {
  home,
  tools,
  ai,
  tanks,
  community,
  profile,
  settings,
  information,
  notifications,
  calculators,
  compatibility,
  stocking,
  history,
}

const String navigationDestinationsKey = 'navigation_destinations';

List<AppDestination> defaultDestinations({
  required bool hasTanks,
  required bool aiEnabled,
}) => [
  AppDestination.home,
  AppDestination.tools,
  if (aiEnabled && !hasTanks) AppDestination.ai else AppDestination.tanks,
  AppDestination.community,
  AppDestination.profile,
];

class NavigationPreferencesState {
  NavigationPreferencesState({
    this.isLoading = true,
    List<AppDestination>? customDestinations,
    this.error,
  }) : customDestinations = customDestinations == null
           ? null
           : List.unmodifiable(customDestinations);

  final bool isLoading;
  final List<AppDestination>? customDestinations;
  final String? error;
}

class NavigationPreferencesNotifier
    extends StateNotifier<NavigationPreferencesState> {
  NavigationPreferencesNotifier({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance,
       super(NavigationPreferencesState()) {
    initialized = _load();
    _pending = initialized;
  }

  final Future<SharedPreferences> Function() _preferencesLoader;
  late final Future<void> initialized;
  late Future<void> _pending;

  static bool _valid(List<AppDestination> destinations) =>
      destinations.length == 5 && destinations.toSet().length == 5;

  Future<void> _load() async {
    try {
      final prefs = await _preferencesLoader();
      final ids = prefs.getStringList(navigationDestinationsKey);
      List<AppDestination>? destinations;
      if (ids != null) {
        final byName = {
          for (final item in AppDestination.values) item.name: item,
        };
        destinations = ids.map((id) {
          final destination = byName[id];
          if (destination == null) {
            throw FormatException('Unknown navigation destination: $id');
          }
          return destination;
        }).toList();
        if (!_valid(destinations)) {
          throw const FormatException('Invalid navigation destinations');
        }
      }
      if (mounted) {
        state = NavigationPreferencesState(
          isLoading: false,
          customDestinations: destinations,
        );
      }
    } catch (error) {
      if (mounted) {
        state = NavigationPreferencesState(
          isLoading: false,
          error: 'Could not load navigation preferences: $error',
        );
      }
    }
  }

  Future<bool> _enqueue(Future<bool> Function() operation) {
    final result = _pending.then<bool>((_) => mounted ? operation() : false);
    _pending = result.then<void>((_) {});
    return result;
  }

  Future<bool> save(List<AppDestination> destinations) {
    final selection = List<AppDestination>.of(destinations);
    return _enqueue(() async {
      if (!_valid(selection)) {
        state = NavigationPreferencesState(
          isLoading: false,
          customDestinations: state.customDestinations,
          error: 'Select exactly five unique destinations',
        );
        return false;
      }
      return _write(selection);
    });
  }

  Future<bool> reset() => _enqueue(() => _write(null));

  Future<bool> _write(List<AppDestination>? selection) async {
    SharedPreferences? prefs;
    try {
      prefs = await _preferencesLoader();
      final success = selection == null
          ? await prefs.remove(navigationDestinationsKey)
          : await prefs.setStringList(
              navigationDestinationsKey,
              selection.map((destination) => destination.name).toList(),
            );
      if (!success) throw StateError('Storage rejected the change');
      if (mounted) {
        state = NavigationPreferencesState(
          isLoading: false,
          customDestinations: selection,
        );
      }
      return true;
    } catch (error) {
      // SharedPreferences updates its cache before the platform write completes.
      try {
        await prefs?.reload();
      } catch (_) {
        // Keep the original write error if refreshing the cache also fails.
      }
      if (mounted) {
        state = NavigationPreferencesState(
          isLoading: false,
          customDestinations: state.customDestinations,
          error: 'Could not save navigation preferences: $error',
        );
      }
      return false;
    }
  }
}

final navigationPreferencesProvider =
    StateNotifierProvider<
      NavigationPreferencesNotifier,
      NavigationPreferencesState
    >((ref) => NavigationPreferencesNotifier());
