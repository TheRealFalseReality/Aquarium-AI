import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'widgets/adaptive_navigation_shell.dart';

class MainLayout extends StatelessWidget {
  final Widget child;
  final String title;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;

  const MainLayout({
    required this.title,
    required this.child,
    this.actions,
    this.bottomNavigationBar,
    this.floatingActionButton,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shell = NavigationShellScope.maybeOf(context);
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          ...?actions,
          PopupMenuButton<String>(
            tooltip: l10n.more,
            onSelected: (value) {
              switch (value) {
                case 'settings':
                  Navigator.pushNamed(context, '/settings');
                  break;
                case 'tools':
                  Navigator.pushNamed(context, '/tools');
                  break;
                case 'customize':
                  Navigator.pushNamed(context, '/appearance');
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'settings', child: Text(l10n.settings)),
              PopupMenuItem(
                value: 'tools',
                child: Text(l10n.toolsAndResources),
              ),
              if (shell != null)
                PopupMenuItem(value: 'customize', child: Text(l10n.appearance)),
            ],
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          final clearance = shell?.bottomClearance ?? 0;
          return MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                bottom: media.padding.bottom > clearance
                    ? media.padding.bottom
                    : clearance,
              ),
            ),
            child: child,
          );
        },
      ),
      bottomNavigationBar: bottomNavigationBar == null
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: shell?.bottomClearance ?? 0),
              child: bottomNavigationBar,
            ),
      floatingActionButton: floatingActionButton == null
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: shell?.bottomClearance ?? 0),
              child: floatingActionButton,
            ),
    );
  }
}
