import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';
import '../providers/navigation_preferences_provider.dart';
import '../providers/tank_provider.dart';
import '../services/analytics_service.dart';

class NavigationShellScope extends InheritedWidget {
  const NavigationShellScope({
    required this.customize,
    required this.rootIsActive,
    required this.handleBack,
    required this.rootNavigatorKey,
    required super.child,
    super.key,
  });

  final VoidCallback customize;
  final bool rootIsActive;
  final VoidCallback handleBack;
  final GlobalKey<NavigatorState> rootNavigatorKey;

  static NavigationShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationShellScope>();

  @override
  bool updateShouldNotify(NavigationShellScope oldWidget) =>
      customize != oldWidget.customize ||
      rootIsActive != oldWidget.rootIsActive;
}

class RootNavigationBackGuard extends StatelessWidget {
  const RootNavigationBackGuard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shell = NavigationShellScope.maybeOf(context);
    final isRootRoute =
        shell != null &&
        Navigator.of(context) == shell.rootNavigatorKey.currentState;
    return PopScope(
      canPop: !isRootRoute || shell.rootIsActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isRootRoute && !shell.rootIsActive) shell.handleBack();
      },
      child: child,
    );
  }
}

class _ModalTrackingObserver extends NavigatorObserver {
  final Set<Route<dynamic>> _modals = {};
  ValueChanged<bool>? onModalChanged;

  void _update(Route<dynamic>? route, {required bool added}) {
    if (route is! PopupRoute) return;
    if (added) {
      _modals.add(route);
    } else {
      _modals.remove(route);
    }
    onModalChanged?.call(_modals.isNotEmpty);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route, added: true);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route, added: false);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route, added: false);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _update(oldRoute, added: false);
    _update(newRoute, added: true);
  }
}

class RootNavigationObserver extends _ModalTrackingObserver {
  ValueChanged<Route<dynamic>?>? onNavigation;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null && route is PageRoute) onNavigation?.call(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (route is PageRoute) onNavigation?.call(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute is PageRoute) onNavigation?.call(newRoute);
  }
}

class AdaptiveNavigationShell extends ConsumerStatefulWidget {
  const AdaptiveNavigationShell({
    required this.rootNavigator,
    required this.rootNavigatorKey,
    required this.rootObserver,
    super.key,
  });

  final Widget rootNavigator;
  final GlobalKey<NavigatorState> rootNavigatorKey;
  final RootNavigationObserver rootObserver;

  @override
  ConsumerState<AdaptiveNavigationShell> createState() =>
      _AdaptiveNavigationShellState();
}

class _AdaptiveNavigationShellState
    extends ConsumerState<AdaptiveNavigationShell> {
  AppDestination _selected = AppDestination.home;
  bool _navigationHidden = false;
  final Set<AppDestination> _visited = {AppDestination.home};
  final Map<AppDestination, GlobalKey<NavigatorState>> _navigatorKeys = {};
  final Map<AppDestination, HeroController> _heroControllers = {};
  final Map<AppDestination, _ModalTrackingObserver> _observers = {};
  final Map<AppDestination, bool> _activeModals = {};

  @override
  void initState() {
    super.initState();
    widget.rootObserver.onNavigation = _showRoot;
    widget.rootObserver.onModalChanged = (active) =>
        _updateModal(AppDestination.home, active);
  }

  @override
  void dispose() {
    widget.rootObserver.onNavigation = null;
    widget.rootObserver.onModalChanged = null;
    super.dispose();
  }

  void _updateModal(AppDestination destination, bool active) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _activeModals[destination] = active;
        if (destination == AppDestination.home && active) {
          _selected = AppDestination.home;
        }
      });
    });
  }

  void _showRoot(Route<dynamic>? route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _selected = AppDestination.home;
          _navigationHidden = route?.settings.name == '/onboarding';
        });
      }
    });
  }

  Future<void> _handleBack() async {
    final navigator = _navigatorKeys[_selected]?.currentState;
    if (navigator != null && await navigator.maybePop()) return;
    if (mounted) setState(() => _selected = AppDestination.home);
  }

  String _route(AppDestination destination) => switch (destination) {
    AppDestination.home => '/',
    AppDestination.tools => '/tools',
    AppDestination.ai => '/chatbot',
    AppDestination.tanks => '/tank-management',
    AppDestination.community => '/community',
    AppDestination.profile => '/profile',
    AppDestination.settings => '/settings',
    AppDestination.information => '/information',
    AppDestination.notifications => '/notifications',
    AppDestination.calculators => '/calculators',
    AppDestination.compatibility => '/compat-ai',
    AppDestination.stocking => '/stocking',
    AppDestination.history => '/analysis-history',
  };

  String _label(AppLocalizations l10n, AppDestination destination) =>
      switch (destination) {
        AppDestination.home => l10n.navigationHome,
        AppDestination.tools => l10n.toolsAndResources,
        AppDestination.ai => l10n.aiChatbot,
        AppDestination.tanks => l10n.myTanks,
        AppDestination.community => l10n.communityTitle,
        AppDestination.profile => l10n.profileTitle,
        AppDestination.settings => l10n.settings,
        AppDestination.information => l10n.information,
        AppDestination.notifications => l10n.allNotifications,
        AppDestination.calculators => l10n.aquariumCalculators,
        AppDestination.compatibility => l10n.aiCompatibilityTool,
        AppDestination.stocking => l10n.aiStockingAssistant,
        AppDestination.history => l10n.analysisHistory,
      };

  IconData _icon(AppDestination destination) => switch (destination) {
    AppDestination.home => Icons.home_outlined,
    AppDestination.tools => Icons.grid_view_rounded,
    AppDestination.ai => Icons.auto_awesome_outlined,
    AppDestination.tanks => Icons.water_outlined,
    AppDestination.community => Icons.people_outline,
    AppDestination.profile => Icons.person_outline,
    AppDestination.settings => Icons.settings_outlined,
    AppDestination.information => Icons.library_books_outlined,
    AppDestination.notifications => Icons.notifications_outlined,
    AppDestination.calculators => Icons.calculate_outlined,
    AppDestination.compatibility => Icons.favorite_border,
    AppDestination.stocking => Icons.water_drop_outlined,
    AppDestination.history => Icons.history,
  };

  bool _requiresAi(AppDestination destination) =>
      destination == AppDestination.ai ||
      destination == AppDestination.compatibility ||
      destination == AppDestination.stocking ||
      destination == AppDestination.history;

  void _logCustomization(String value) {
    AnalyticsService.logSettingsChange(
      settingName: 'navigation_layout',
      newValue: value,
    ).catchError((Object error, StackTrace stack) {
      debugPrint('Could not log navigation setting change: $error');
    });
  }

  void _select(AppDestination destination) {
    if (_requiresAi(destination) && !ref.read(appSettingsProvider).enableAI) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.navigationAiDisabled),
        ),
      );
      return;
    }
    if (_selected == destination) {
      final navigator = destination == AppDestination.home
          ? widget.rootNavigatorKey.currentState
          : _navigatorKeys[destination]?.currentState;
      navigator?.popUntil((route) => route.isFirst);
      return;
    }
    AnalyticsService.logNavigation(
      from: AnalyticsService.currentScreen,
      to: AnalyticsService.routeToScreenName(_route(destination)),
      method: 'adaptive_navigation',
    );
    setState(() {
      _visited.add(destination);
      _selected = destination;
    });
  }

  Future<void> _customize(List<AppDestination> current) async {
    final navigatorContext = _selected == AppDestination.home
        ? widget.rootNavigatorKey.currentContext
        : _navigatorKeys[_selected]?.currentContext;
    if (navigatorContext == null) return;
    final l10n = AppLocalizations.of(navigatorContext)!;
    var choices = List<AppDestination>.of(current);
    String? error;
    var saving = false;
    await showDialog<void>(
      context: navigatorContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l10n.navigationCustomize),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.navigationCustomizeHint),
                const SizedBox(height: 12),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                for (var index = 0; index < choices.length; index++)
                  DropdownButtonFormField<AppDestination>(
                    key: ValueKey('${index}_${choices[index].name}'),
                    initialValue: choices[index],
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.navigationPosition(index + 1),
                    ),
                    items: [
                      for (final destination in AppDestination.values)
                        DropdownMenuItem(
                          value: destination,
                          child: Text(
                            _label(l10n, destination),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      update(() {
                        final oldIndex = choices.indexOf(value);
                        if (oldIndex != -1) choices[oldIndex] = choices[index];
                        choices[index] = value;
                      });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      update(() {
                        saving = true;
                        error = null;
                      });
                      final ok = await ref
                          .read(navigationPreferencesProvider.notifier)
                          .reset();
                      if (!context.mounted) return;
                      if (ok) {
                        _logCustomization('adaptive_default');
                        Navigator.pop(context);
                      } else {
                        update(() {
                          saving = false;
                          error = l10n.navigationSaveError;
                        });
                      }
                    },
              child: Text(l10n.navigationResetDefault),
            ),
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      update(() {
                        saving = true;
                        error = null;
                      });
                      final ok = await ref
                          .read(navigationPreferencesProvider.notifier)
                          .save(choices);
                      if (!context.mounted) return;
                      if (ok) {
                        _logCustomization('custom');
                        Navigator.pop(context);
                      } else {
                        update(() {
                          saving = false;
                          error = l10n.navigationSaveError;
                        });
                      }
                    },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navigator(AppDestination destination) {
    if (destination == AppDestination.home) return widget.rootNavigator;
    final key = _navigatorKeys.putIfAbsent(
      destination,
      () => GlobalKey<NavigatorState>(),
    );
    final observer = _observers.putIfAbsent(destination, () {
      return _ModalTrackingObserver()
        ..onModalChanged = (active) => _updateModal(destination, active);
    });
    return HeroControllerScope(
      controller: _heroControllers.putIfAbsent(
        destination,
        MaterialApp.createMaterialHeroController,
      ),
      child: Navigator(
        key: key,
        observers: [observer],
        initialRoute: _route(destination),
        onGenerateInitialRoutes: (navigator, initialRoute) => [
          navigator.widget.onGenerateRoute!(RouteSettings(name: initialRoute))!,
        ],
        onGenerateRoute: (settings) {
          final generator =
              widget.rootNavigatorKey.currentState?.widget.onGenerateRoute;
          if (generator == null) {
            throw StateError('Root navigator route generator is unavailable');
          }
          return generator(settings);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preferences = ref.watch(navigationPreferencesProvider);
    final tanks = ref.watch(tankProvider);
    final settings = ref.watch(appSettingsProvider);
    final loading =
        preferences.isLoading ||
        tanks.isLoading ||
        settings.isLoading ||
        (preferences.customDestinations == null &&
            tanks.error != null &&
            tanks.tanks.isEmpty);
    final destinations =
        preferences.customDestinations ??
        defaultDestinations(
          hasTanks: tanks.tanks.isNotEmpty,
          aiEnabled: settings.enableAI,
        );
    final index = destinations.indexOf(_selected);
    final visited = _visited.toList();
    final colors = Theme.of(context).colorScheme;
    final modalActive = _activeModals[_selected] ?? false;
    Widget coveredNavigation(Widget child) {
      return ExcludeSemantics(
        excluding: modalActive,
        child: AbsorbPointer(
          absorbing: modalActive,
          child: Stack(
            children: [
              child,
              if (modalActive)
                const Positioned.fill(child: ColoredBox(color: Colors.black54)),
            ],
          ),
        ),
      );
    }

    final body = IndexedStack(
      index: visited.indexOf(_selected),
      children: [for (final item in visited) _navigator(item)],
    );

    return NavigationShellScope(
      customize: () => _customize(destinations),
      rootIsActive: _selected == AppDestination.home,
      handleBack: _handleBack,
      rootNavigatorKey: widget.rootNavigatorKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          return Column(
            children: [
              if (preferences.error != null)
                Material(
                  color: colors.errorContainer,
                  child: ListTile(
                    title: Text(l10n.navigationLoadError),
                    trailing: TextButton(
                      onPressed: () => _customize(destinations),
                      child: Text(l10n.edit),
                    ),
                  ),
                ),
              Expanded(
                child: Row(
                  children: [
                    if (wide && !loading && !_navigationHidden)
                      coveredNavigation(
                        NavigationRail(
                          scrollable: true,
                          selectedIndex: index < 0 ? null : index,
                          onDestinationSelected: (value) =>
                              _select(destinations[value]),
                          labelType: NavigationRailLabelType.all,
                          destinations: [
                            for (final item in destinations)
                              NavigationRailDestination(
                                icon: Icon(_icon(item)),
                                label: Text(_label(l10n, item)),
                              ),
                          ],
                        ),
                      ),
                    Expanded(child: body),
                  ],
                ),
              ),
              if (!wide && !keyboardOpen && !loading && !_navigationHidden)
                coveredNavigation(
                  Material(
                    color: colors.surfaceContainer,
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          for (final item in destinations)
                            Expanded(
                              child: Semantics(
                                selected: item == _selected,
                                button: true,
                                child: InkWell(
                                  onTap: () => _select(item),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: item == _selected
                                                ? colors.secondaryContainer
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Icon(
                                            _icon(item),
                                            color: item == _selected
                                                ? colors.onSecondaryContainer
                                                : colors.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _label(l10n, item),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
