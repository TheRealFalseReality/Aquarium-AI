import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../main_layout.dart';
import '../providers/app_settings_provider.dart';
import '../providers/customization_provider.dart';
import '../providers/purchase_provider.dart';
import '../services/analytics_service.dart';
import '../widgets/remove_ads_dialog.dart';

class ToolsHubScreen extends ConsumerStatefulWidget {
  const ToolsHubScreen({super.key});

  @override
  ConsumerState<ToolsHubScreen> createState() => _ToolsHubScreenState();
}

class _ToolsHubScreenState extends ConsumerState<ToolsHubScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView(screenName: 'tools_hub');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider);
    final adsRemoved = ref.watch(purchaseProvider).adsRemoved;
    final customization = ref.watch(customizationProvider);
    final colors = Theme.of(context).colorScheme;

    Widget destination(IconData icon, String label, String route) {
      return Card(
        elevation: 0,
        color: colors.surfaceContainerLow,
        child: ListTile(
          leading: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: colors.primary),
          ),
          title: Text(label),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.pushNamed(context, route),
        ),
      );
    }

    final items = <String, Widget>{
      if (settings.enableAI) ...{
        'chatbot': destination(
          Icons.chat_bubble_outline,
          l10n.aiChatbot,
          '/chatbot',
        ),
        'compat-ai': destination(
          Icons.auto_awesome_outlined,
          l10n.aiCompatibilityTool,
          '/compat-ai',
        ),
        'stocking': destination(
          Icons.water_drop_outlined,
          l10n.aiStockingAssistant,
          '/stocking',
        ),
        'analysis-history': destination(
          Icons.history,
          l10n.analysisHistory,
          '/analysis-history',
        ),
      },
      'calculators': destination(
        Icons.science_outlined,
        l10n.aquariumCalculators,
        '/calculators',
      ),
      'tank-volume': destination(
        Icons.view_in_ar,
        l10n.tankVolumeCalculator,
        '/tank-volume',
      ),
      'substrate': destination(
        Icons.grass_outlined,
        l10n.substrateCalculator,
        '/substrate',
      ),
      'dosing-calculator': destination(
        Icons.calculate_outlined,
        l10n.dosingCalculator,
        '/dosing-calculator',
      ),
      'compat-browser': destination(
        Icons.grid_view_rounded,
        l10n.fishCompatBrowser,
        '/compat-browser',
      ),
      'notifications': destination(
        Icons.notifications_outlined,
        l10n.allNotifications,
        '/notifications',
      ),
      'community': destination(
        Icons.people_outline,
        l10n.communityTitle,
        '/community',
      ),
      'profile': destination(
        Icons.person_outline,
        l10n.profileTitle,
        '/profile',
      ),
      'information': destination(
        Icons.library_books_outlined,
        l10n.information,
        '/information',
      ),
      'developer-message': destination(
        Icons.campaign_outlined,
        l10n.developerMessage,
        '/developer-message',
      ),
    };
    final orderedIds = applyCustomOrder(
      items.keys.toList(),
      customization.sidebarOrder,
    );

    return MainLayout(
      title: l10n.toolsAndResources,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            l10n.toolsAndResources,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          for (final id in orderedIds)
            if (!customization.hiddenSidebarItems.contains(id)) items[id]!,
          if (settings.enableAI)
            destination(
              Icons.photo_camera_outlined,
              l10n.photoAnalyzer,
              '/photo-analyzer',
            ),
          destination(Icons.water, l10n.myTanks, '/tank-management'),
          destination(Icons.palette_outlined, l10n.appearance, '/appearance'),
          destination(Icons.info_outline, l10n.about, '/about'),
          destination(Icons.settings_outlined, l10n.settings, '/settings'),
          if (kDebugMode)
            destination(
              Icons.bug_report_outlined,
              'Fish Compat Editor',
              '/fishcompat-editor',
            ),
          if (!kIsWeb && !adsRemoved && !(kDebugMode && settings.debugHideAds))
            Card(
              elevation: 0,
              color: colors.surfaceContainerLow,
              child: ListTile(
                leading: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.block),
                ),
                title: Text(l10n.removeAds),
                onTap: () => showRemoveAdsDialog(context),
              ),
            ),
        ],
      ),
    );
  }
}
