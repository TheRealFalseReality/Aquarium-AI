import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';
import '../providers/navigation_preferences_provider.dart';
import '../screens/changelog_screen.dart';
import '../services/analytics_service.dart';

class NavigationShellScope extends InheritedWidget {
  const NavigationShellScope({
    required this.customize,
    required this.bottomClearance,
    required super.child,
    super.key,
  });

  final VoidCallback customize;
  final double bottomClearance;

  static NavigationShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationShellScope>();

  @override
  bool updateShouldNotify(NavigationShellScope oldWidget) =>
      customize != oldWidget.customize ||
      bottomClearance != oldWidget.bottomClearance;
}

/// Reserves space for the shell overlays inside a Scaffold, without shrinking
/// the Scaffold's background.
Widget? navigationClearanceBar(BuildContext context, [Widget? child]) {
  final clearance = NavigationShellScope.maybeOf(context)?.bottomClearance ?? 0;
  if (clearance == 0) return child;
  return Padding(
    padding: EdgeInsets.only(bottom: clearance),
    child: child ?? const SizedBox.shrink(),
  );
}

class _RootBackEntry extends PopEntry<Object?> {
  @override
  final ValueNotifier<bool> canPopNotifier = ValueNotifier(true);
  VoidCallback? handleBack;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop && !canPopNotifier.value) handleBack?.call();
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
  final _backEntry = _RootBackEntry();

  void _registerBackEntry(Route<dynamic>? route) {
    if (route is PageRoute) route.registerPopEntry(_backEntry);
  }

  void _unregisterBackEntry(Route<dynamic>? route) {
    if (route is PageRoute) route.unregisterPopEntry(_backEntry);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _registerBackEntry(route);
    if (previousRoute != null && route is PageRoute) onNavigation?.call(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _unregisterBackEntry(route);
    if (route is PageRoute) onNavigation?.call(previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _unregisterBackEntry(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _unregisterBackEntry(oldRoute);
    _registerBackEntry(newRoute);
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
  AppDestination _selectedDestination = AppDestination.home;
  AppDestination get _selected => _selectedDestination;
  set _selected(AppDestination destination) {
    _selectedDestination = destination;
    widget.rootObserver._backEntry.canPopNotifier.value =
        destination == AppDestination.home;
  }

  bool _navigationHidden = false;
  bool _startupPending = true;
  bool _startupScheduled = false;
  bool _wasOnboarding = false;
  AppDestination? _rootModalOrigin;
  String? _releaseVersion;
  static const _releaseVersionKey = 'changelog_shown_version';
  static const _releaseShownAtKey = 'changelog_banner_shown_at';
  static const _releaseLifetime = Duration(days: 3);
  final Set<AppDestination> _visited = {AppDestination.home};
  final Map<AppDestination, GlobalKey<NavigatorState>> _navigatorKeys = {};
  final Map<AppDestination, HeroController> _heroControllers = {};
  final Map<AppDestination, FocusScopeNode> _tabFocusScopes = {};
  final Map<AppDestination, _ModalTrackingObserver> _observers = {};
  final Map<AppDestination, bool> _activeModals = {};
  final Map<AppDestination, String?> _activePages = {};

  @override
  void initState() {
    super.initState();
    widget.rootObserver._backEntry.handleBack = _handleBack;
    widget.rootObserver.onNavigation = _showRoot;
    widget.rootObserver.onModalChanged = (active) =>
        _updateModal(AppDestination.home, active);
    widget.rootObserver.onPageChanged = (route) =>
        _updatePage(AppDestination.home, route);
    _loadReleaseBanner();
  }

  Future<void> _loadReleaseBanner() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getString(_releaseVersionKey);
      if (previous != info.version) {
        if (!await prefs.setInt(
              _releaseShownAtKey,
              DateTime.now().millisecondsSinceEpoch,
            ) ||
            !await prefs.setString(_releaseVersionKey, info.version)) {
          throw StateError('Storage rejected release banner state');
        }
      } else {
        final shown = prefs.getInt(_releaseShownAtKey);
        if (shown == null) return;
        if (DateTime.now().difference(
              DateTime.fromMillisecondsSinceEpoch(shown),
            ) >=
            _releaseLifetime) {
          if (!await prefs.remove(_releaseShownAtKey)) {
            throw StateError('Storage rejected release banner expiry');
          }
          return;
        }
      }
      if (mounted) setState(() => _releaseVersion = info.version);
    } catch (error) {
      debugPrint('Could not load release banner: $error');
    }
  }

  Future<void> _dismissReleaseBanner({bool open = false}) async {
    final navigator = _selected == AppDestination.home
        ? widget.rootNavigatorKey.currentState
        : _navigatorKeys[_selected]?.currentState;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.remove(_releaseShownAtKey)) {
        throw StateError('Storage rejected release banner dismissal');
      }
      if (!mounted) return;
      setState(() => _releaseVersion = null);
      if (open && navigator != null && navigator.mounted) {
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const ChangelogScreen()),
        );
      }
    } catch (error) {
      debugPrint('Could not dismiss release banner: $error');
      if (navigator?.context case final context? when context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.navigationSaveError),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final focusScope in _tabFocusScopes.values) {
      focusScope.dispose();
    }
    widget.rootObserver._backEntry.handleBack = null;
    widget.rootObserver._backEntry.canPopNotifier.value = true;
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
    if (destination == AppDestination.home) {
      final focusEnabled = active || _selected == AppDestination.home;
      final focusScope = _tabFocusScopes[AppDestination.home];
      if (focusScope != null) {
        focusScope
          ..canRequestFocus = focusEnabled
          ..descendantsAreFocusable = focusEnabled
          ..descendantsAreTraversable = focusEnabled;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        final wasActive = _activeModals[destination] ?? false;
        _activeModals[destination] = active;
        if (destination == AppDestination.home) {
          if (active && !wasActive) {
            _rootModalOrigin = _selected;
            _selected = AppDestination.home;
          } else if (!active && wasActive) {
            if (_rootModalOrigin case final origin?) _selected = origin;
            _rootModalOrigin = null;
          }
        }
      });
    });
  }

  void _showRoot(Route<dynamic>? route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _rootModalOrigin = null;
          if (_wasOnboarding && route?.settings.name == '/') {
            _startupPending = true;
          }
          _selected = AppDestination.home;
          _navigationHidden = route?.settings.name == '/onboarding';
          _wasOnboarding = _navigationHidden;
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
    AppDestination.tankVolume => '/tank-volume',
    AppDestination.substrate => '/substrate',
    AppDestination.dosingCalculator => '/dosing-calculator',
    AppDestination.compatibilityBrowser => '/compat-browser',
    AppDestination.photoAnalyzer => '/photo-analyzer',
  };

  static String destinationLabel(
    AppLocalizations l10n,
    AppDestination destination,
  ) => switch (destination) {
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
    AppDestination.tankVolume => l10n.tankVolumeCalculator,
    AppDestination.substrate => l10n.substrateCalculator,
    AppDestination.dosingCalculator => l10n.dosingCalculator,
    AppDestination.compatibilityBrowser => l10n.fishCompatBrowser,
    AppDestination.photoAnalyzer => l10n.photoAnalyzer,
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
    AppDestination.tankVolume => Icons.view_in_ar,
    AppDestination.substrate => Icons.grass_outlined,
    AppDestination.dosingCalculator => Icons.calculate_outlined,
    AppDestination.compatibilityBrowser => Icons.grid_view,
    AppDestination.photoAnalyzer => Icons.camera_alt_outlined,
  };

  bool _requiresAi(AppDestination destination) =>
      destination == AppDestination.ai ||
      destination == AppDestination.compatibility ||
      destination == AppDestination.stocking ||
      destination == AppDestination.history ||
      destination == AppDestination.photoAnalyzer;

  void _logCustomization(String value) {
    AnalyticsService.logSettingsChange(
      settingName: 'navigation_layout',
      newValue: value,
    ).catchError((Object error, StackTrace stack) {
      debugPrint('Could not log navigation setting change: $error');
    });
  }

  void _select(AppDestination destination) {
    _startupPending = false;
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
      if (navigator != null) {
        navigator.popUntil((route) {
          if (route.isFirst) return true;
          if (route.popDisposition == RoutePopDisposition.doNotPop) {
            navigator.maybePop();
            return true;
          }
          return false;
        });
      }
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || (_activeModals[AppDestination.home] ?? false)) return;
      _tabFocusScopes[destination]?.requestFocus();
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
                            destinationLabel(l10n, destination),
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
    if (_startupPending && !_startupScheduled && !loading) {
      _startupScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startupScheduled = false;
        if (!mounted || !_startupPending) return;
        if (_navigationHidden ||
            (_activeModals[AppDestination.home] ?? false) ||
            _activePages[AppDestination.home] != '/') {
          return;
        }
        final destination = preferences.startupDestination;
        setState(() {
          _startupPending = false;
          _selected = _requiresAi(destination) && !settings.enableAI
              ? AppDestination.home
              : destination;
          _visited.add(_selected);
        });
      });
    }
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
      children: [
        for (final item in visited)
          FocusScope(
            node: _tabFocusScopes.putIfAbsent(
              item,
              () => FocusScopeNode(debugLabel: 'navigation_tab_${item.name}'),
            ),
            canRequestFocus:
                item == _selected ||
                item == AppDestination.home &&
                    (_activeModals[AppDestination.home] ?? false),
            descendantsAreFocusable:
                item == _selected ||
                item == AppDestination.home &&
                    (_activeModals[AppDestination.home] ?? false),
            descendantsAreTraversable:
                item == _selected ||
                item == AppDestination.home &&
                    (_activeModals[AppDestination.home] ?? false),
            child: TickerMode(
              enabled: item == _selected,
              child: _navigator(item),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final showNavigation = !loading && !_navigationHidden;
        final showBottomBar = !wide && !keyboardOpen && showNavigation;
        final showRelease =
            showNavigation && !keyboardOpen && _releaseVersion != null;
        final labelStyle = Theme.of(context).textTheme.labelSmall;
        final labelWidth = (constraints.maxWidth - 32) / destinations.length;
        var labelHeight = 0.0;
        for (final item in destinations) {
          final painter = TextPainter(
            text: TextSpan(
              text: destinationLabel(l10n, item),
              style: labelStyle,
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.maybeLocaleOf(context),
          )..layout(maxWidth: labelWidth.clamp(0, double.infinity));
          if (painter.height > labelHeight) labelHeight = painter.height;
          painter.dispose();
        }
        // Vertical padding, icon (including selected border), label gap.
        final navigationHeight = 59.0 + labelHeight;
        final barClearance = showBottomBar
            ? 20.0 + MediaQuery.paddingOf(context).bottom + navigationHeight
            : showRelease
            ? 12.0 + MediaQuery.paddingOf(context).bottom
            : 0.0;
        final bottomClearance = barClearance + (showRelease ? 72 : 0);
        return NavigationShellScope(
          customize: () => _customize(destinations),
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
                                        destinationLabel(l10n, item),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: ColoredBox(
                            color: colors.surface,
                            child: body,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (showRelease)
                Positioned(
                  bottom: barClearance,
                  left: 12,
                  right: 12,
                  height: 64,
                  child: coveredNavigation(
                    Material(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: InkWell(
                              key: const Key('changelog_banner_tap_area'),
                              onTap: () => _dismissReleaseBanner(open: true),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.new_releases,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${l10n.changelog} · v$_releaseVersion',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Semantics(
                            label: l10n.close,
                            button: true,
                            child: InkWell(
                              key: const Key('changelog_banner_dismiss'),
                              onTap: _dismissReleaseBanner,
                              child: const SizedBox(
                                width: 48,
                                height: 64,
                                child: Icon(Icons.close),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              border:
                                                  destinations[position] ==
                                                      _selected
                                                  ? Border.all(
                                                      color: colors.primary,
                                                      width: 1.5,
                                                    )
                                                  : null,
                                              color:
                                                  destinations[position] ==
                                                      _selected
                                                  ? colors.primaryContainer
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Icon(
                                              _icon(destinations[position]),
                                              size: 24,
                                              color:
                                                  destinations[position] ==
                                                      _selected
                                                  ? colors.onPrimaryContainer
                                                  : colors.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          SizedBox(
                                            height: labelHeight,
                                            child: Text(
                                              destinationLabel(
                                                l10n,
                                                destinations[position],
                                              ),
                                              textAlign: TextAlign.center,
                                              style: Theme.of(
                                                context,
                                              ).textTheme.labelSmall,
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
            ],
          ),
        );
      },
    );
  }
}

class StartupDestinationSetting extends ConsumerWidget {
  const StartupDestinationSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final preferences = ref.watch(navigationPreferencesProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DropdownButtonFormField<AppDestination>(
          key: ValueKey(preferences),
          initialValue: preferences.startupDestination,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.startupDestination,
            helperText: l10n.startupDestinationHint,
            helperMaxLines: 3,
          ),
          items: [
            for (final destination in AppDestination.values)
              DropdownMenuItem(
                value: destination,
                child: Text(
                  _AdaptiveNavigationShellState.destinationLabel(
                    l10n,
                    destination,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: preferences.isLoading
              ? null
              : (destination) async {
                  if (destination == null) return;
                  final success = await ref
                      .read(navigationPreferencesProvider.notifier)
                      .setStartupDestination(destination);
                  if (!context.mounted) return;
                  if (!success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.navigationSaveError)),
                    );
                    return;
                  }
                  AnalyticsService.logSettingsChange(
                    settingName: 'startup_destination',
                    newValue: destination.name,
                    oldValue: preferences.startupDestination.name,
                  ).catchError((Object error, StackTrace stack) {
                    debugPrint('Could not log startup destination: $error');
                  });
                },
        ),
      ),
    );
  }
}
