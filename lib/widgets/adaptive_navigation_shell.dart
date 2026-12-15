import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';
import '../providers/navigation_preferences_provider.dart';
import '../services/analytics_service.dart';

class NavigationShellScope extends InheritedWidget {
  const NavigationShellScope({
    required this.customize,
    required this.rootIsActive,
    required this.handleBack,
    required this.rootNavigatorKey,
    this.bottomClearance = 0,
    required super.child,
    super.key,
  });

  final VoidCallback customize;
  final bool rootIsActive;
  final VoidCallback handleBack;
  final GlobalKey<NavigatorState> rootNavigatorKey;
  final double bottomClearance;

  static NavigationShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationShellScope>();

  @override
  bool updateShouldNotify(NavigationShellScope oldWidget) =>
      customize != oldWidget.customize ||
      bottomClearance != oldWidget.bottomClearance ||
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
  ValueChanged<String?>? onPageChanged;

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
    if (route is PageRoute) onPageChanged?.call(route.settings.name);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route, added: false);
    if (route is PageRoute) {
      onPageChanged?.call(previousRoute?.settings.name);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _update(route, added: false);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _update(oldRoute, added: false);
    _update(newRoute, added: true);
    if (newRoute is PageRoute) onPageChanged?.call(newRoute.settings.name);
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
  final Map<AppDestination, String?> _activePages = {};

  @override
  void initState() {
    super.initState();
    widget.rootObserver.onNavigation = _showRoot;
    widget.rootObserver.onModalChanged = (active) =>
        _updateModal(AppDestination.home, active);
    widget.rootObserver.onPageChanged = (route) =>
        _updatePage(AppDestination.home, route);
  }

  @override
  void dispose() {
    widget.rootObserver.onNavigation = null;
    widget.rootObserver.onModalChanged = null;
    widget.rootObserver.onPageChanged = null;
    super.dispose();
  }

  void _updatePage(AppDestination destination, String? route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _activePages[destination] = route);
    });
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
        AppDestination.tools => l10n.navigationTools,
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
        ..onModalChanged = ((active) => _updateModal(destination, active))
        ..onPageChanged = ((route) => _updatePage(destination, route));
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
    final settings = ref.watch(appSettingsProvider);
    final loading = preferences.isLoading || settings.isLoading;
    final destinations =
        preferences.customDestinations ?? defaultDestinations();
    final index = destinations.indexOf(_selected);
    final visited = _visited.toList();
    final colors = Theme.of(context).colorScheme;
    final modalActive = _activeModals[_selected] ?? false;
    Widget coveredNavigation(Widget child) {
      return ExcludeSemantics(
        excluding: modalActive,
        child: IgnorePointer(
          ignoring: modalActive,
          child: Opacity(opacity: modalActive ? 0 : 1, child: child),
        ),
      );
    }

    final body = IndexedStack(
      index: visited.indexOf(_selected),
      children: [for (final item in visited) _navigator(item)],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final showNavigation = !loading && !_navigationHidden;
        final showBottomBar = !wide && !keyboardOpen && showNavigation;
        final bottomClearance = showBottomBar
            ? 120.0 + MediaQuery.paddingOf(context).bottom
            : 0.0;
        return NavigationShellScope(
          customize: () => _customize(destinations),
          rootIsActive: _selected == AppDestination.home,
          handleBack: _handleBack,
          rootNavigatorKey: widget.rootNavigatorKey,
          bottomClearance: bottomClearance,
          child: Stack(
            children: [
              Column(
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
                        if (wide && showNavigation)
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
                                    label: SizedBox(
                                      width: 96,
                                      child: Text(
                                        _label(l10n, item),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Expanded(child: body),
                      ],
                    ),
                  ),
                ],
              ),
              if (showBottomBar)
                Positioned(
                  bottom: 12 + MediaQuery.paddingOf(context).bottom,
                  left: 12,
                  right: 12,
                  child: coveredNavigation(
                    Material(
                      key: const ValueKey('floating-navigation'),
                      elevation: 8,
                      borderRadius: BorderRadius.circular(28),
                      clipBehavior: Clip.antiAlias,
                      color: colors.surfaceContainer,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (
                              var position = 0;
                              position < destinations.length;
                              position++
                            )
                              Expanded(
                                child: Semantics(
                                  selected: destinations[position] == _selected,
                                  button: true,
                                  child: InkWell(
                                    onTap: () =>
                                        _select(destinations[position]),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: position == 2 ? 8 : 4,
                                            ),
                                            decoration: BoxDecoration(
                                              border: position == 2
                                                  ? Border.all(
                                                      color: colors.primary,
                                                      width: 1.5,
                                                    )
                                                  : null,
                                              color: position == 2
                                                  ? colors.primaryContainer
                                                  : destinations[position] ==
                                                        _selected
                                                  ? colors.secondaryContainer
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Icon(
                                              _icon(destinations[position]),
                                              size: position == 2 ? 30 : 24,
                                              color: position == 2
                                                  ? colors.onPrimaryContainer
                                                  : destinations[position] ==
                                                        _selected
                                                  ? colors.onSecondaryContainer
                                                  : colors.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          SizedBox(
                                            height: 28,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                _label(
                                                  l10n,
                                                  destinations[position],
                                                ),
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall,
                                              ),
                                            ),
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
                ),
              if (showNavigation &&
                  !keyboardOpen &&
                  !modalActive &&
                  preferences.showChatAssistant &&
                  settings.enableAI &&
                  _selected != AppDestination.ai &&
                  _activePages[_selected] != '/chatbot')
                Positioned(
                  right: 16,
                  bottom: bottomClearance + 88,
                  child: Material(
                    elevation: 6,
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(28),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ChatShortcutButton(
                          label: l10n.aiChatbot,
                          onTap: () => _select(AppDestination.ai),
                          icon: Icons.chat_bubble_outline,
                        ),
                        _ChatShortcutButton(
                          label: l10n.hideChatAssistant,
                          onTap: () async {
                            final ok = await ref
                                .read(navigationPreferencesProvider.notifier)
                                .setChatAssistantVisible(false);
                            if (!mounted) return;
                            if (ok) {
                              _logCustomization('chat_shortcut_hidden');
                            } else {
                              final currentContext =
                                  _selected == AppDestination.home
                                  ? widget.rootNavigatorKey.currentContext
                                  : _navigatorKeys[_selected]?.currentContext;
                              if (currentContext != null &&
                                  currentContext.mounted) {
                                ScaffoldMessenger.of(currentContext)
                                    .showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.navigationSaveError),
                                      ),
                                    );
                              }
                            }
                          },
                          icon: Icons.close,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ChatShortcutButton extends StatelessWidget {
  const _ChatShortcutButton({
    required this.label,
    required this.onTap,
    required this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    ),
  );
}

class ChatAssistantSetting extends ConsumerWidget {
  const ChatAssistantSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final preferences = ref.watch(navigationPreferencesProvider);
    return SwitchListTile(
      title: Text(l10n.showChatAssistant),
      subtitle: Text(l10n.showChatAssistantDescription),
      value: preferences.showChatAssistant,
      onChanged: preferences.isLoading
          ? null
          : (value) async {
              final ok = await ref
                  .read(navigationPreferencesProvider.notifier)
                  .setChatAssistantVisible(value);
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.navigationSaveError)),
                );
                return;
              }
              AnalyticsService.logSettingsChange(
                settingName: 'show_chat_assistant',
                newValue: value.toString(),
              ).catchError((Object error, StackTrace stack) {
                debugPrint(
                  'Could not log chat shortcut setting change: $error',
                );
              });
            },
    );
  }
}
