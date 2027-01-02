import 'dart:typed_data';

import 'package:fish_ai/models/analysis_result.dart';
import 'package:fish_ai/models/automation_script.dart';
import 'package:fish_ai/models/fish_info_result.dart';
import 'package:fish_ai/models/photo_analysis_result.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../main_layout.dart';
import '../providers/chat_provider.dart';
import '../providers/community_provider.dart' show authStateProvider;
import '../providers/tank_provider.dart';
import '../services/analytics_service.dart';
import '../utils/share_utils.dart';
import '../widgets/ad_component.dart';
import '../widgets/ai_error_dialog.dart';
import '../widgets/mini_ai_chip.dart';
import './analysis_result_screen.dart';
import './automation_script_result_screen.dart';
import './automation_script_screen.dart';
import './fish_info_result_screen.dart';
import './fish_info_screen.dart';
import './photo_analysis_result_screen.dart';
import './photo_analysis_screen.dart';
import './water_parameter_analysis_screen.dart';

class ChatbotScreen extends ConsumerStatefulWidget {
  final bool autoOpenPhotoAnalyzer;
  final bool autoOpenWaterAnalysis;
  final bool autoOpenFishInfo;
  final String? initialPrompt;

  const ChatbotScreen({
    super.key,
    this.autoOpenPhotoAnalyzer = false,
    this.autoOpenWaterAnalysis = false,
    this.autoOpenFishInfo = false,
    this.initialPrompt,
  });

  @override
  ChatbotScreenState createState() => ChatbotScreenState();
}

class ChatbotScreenState extends ConsumerState<ChatbotScreen>
    with TickerProviderStateMixin {
  String? _expandedMenu = 'ai_tools';
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  bool _showScrollButton = false;
  bool _sending = false;
  late AnimationController _sendIconController;
  bool _autoOpened = false;

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView(screenName: 'chatbot_screen');
    _scrollController.addListener(_scrollListener);
    _inputFocusNode.addListener(() => setState(() {}));
    _sendIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    if (widget.initialPrompt != null && widget.initialPrompt!.trim().isNotEmpty) {
      _inputController.text = widget.initialPrompt!.trim();
    }
    // If requested via route arguments, open the appropriate tool after first frame
    if (widget.autoOpenPhotoAnalyzer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_autoOpened) {
          _autoOpened = true;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PhotoAnalysisScreen()),
          );
        }
      });
    } else if (widget.autoOpenWaterAnalysis) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_autoOpened) {
          _autoOpened = true;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WaterParameterAnalysisScreen(),
            ),
          );
        }
      });
    } else if (widget.autoOpenFishInfo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_autoOpened) {
          _autoOpened = true;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FishInfoScreen()),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    _inputController.dispose();
    _inputFocusNode.dispose();
    _sendIconController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    final shouldShow =
        _scrollController.position.pixels <
        _scrollController.position.maxScrollExtent - 100;
    if (shouldShow != _showScrollButton) {
      setState(() => _showScrollButton = shouldShow);
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _sendCurrentMessage() async {
    final chatNotifier = ref.read(chatProvider.notifier);
    final text = _inputController.text.trim();
    if (text.isEmpty || _sending) return;

    // Log AI interaction
    AnalyticsService.logAIInteraction(
      interactionType: 'chat_message',
      feature: 'chatbot',
      additionalData: {
        'message_length': text.length,
        'has_question_mark': text.contains('?') ? 'true' : 'false',
      },
    );

    setState(() => _sending = true);
    _sendIconController.forward(from: 0);
    chatNotifier.sendMessage(text);
    _inputController.clear();
    await Future.delayed(const Duration(milliseconds: 250));
    if (mounted) {
      setState(() => _sending = false);
    }
  }

  Future<void> _showCreateConversationDialog({
    required bool copyCurrentMessages,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final tanks = ref.read(tankProvider).tanks;
    final chatNotifier = ref.read(chatProvider.notifier);
    final active = chatNotifier.activeConversation;
    final nameController = TextEditingController();
    String? selectedTankId = active?.tankId;

    final created = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(l10n.chatbotNewConversation),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l10n.chatbotConversationNameLabel,
                        hintText: l10n.chatbotConversationNameHint,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedTankId ?? '__none__',
                      decoration: InputDecoration(
                        labelText: l10n.chatbotConversationTankLabel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '__none__',
                          child: Text(l10n.chatbotNoTankOption),
                        ),
                        ...tanks.map(
                          (tank) => DropdownMenuItem(
                            value: tank.id,
                            child: Text(tank.name),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedTankId = value == '__none__' ? null : value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () async {
                    final trimmed = nameController.text.trim();
                    if (trimmed.isEmpty) return;
                    await chatNotifier.createConversation(
                      name: trimmed,
                      tankId: selectedTankId,
                      copyCurrentMessages: copyCurrentMessages,
                    );
                    if (context.mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );

    if (created == true && mounted) {
      AnalyticsService.logFeatureUsed(
        featureName: 'chat_conversation_created',
        parameters: {
          'copied_messages': copyCurrentMessages.toString(),
          'has_tank': (selectedTankId != null).toString(),
        },
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.chatbotConversationSaved)));
    }
  }

  Future<void> _openConversationManager() async {
    final l10n = AppLocalizations.of(context)!;
    final tanks = ref.read(tankProvider).tanks;
    final chatNotifier = ref.read(chatProvider.notifier);
    String selectedFilter = '__all__';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final activeConversation = chatNotifier.activeConversation;
            final conversations = chatNotifier.conversations.where((c) {
              if (selectedFilter == '__all__') return true;
              if (selectedFilter == '__none__') return c.tankId == null;
              return c.tankId == selectedFilter;
            }).toList();
            final tankNameById = {for (final tank in tanks) tank.id: tank.name};

            String tankNameFor(String? tankId) {
              if (tankId == null) return l10n.chatbotNoTankOption;
              final knownName = tankNameById[tankId];
              if (knownName != null) return knownName;
              return l10n.chatbotUnknownTank;
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.chatbotConversationsTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedFilter,
                      decoration: InputDecoration(
                        labelText: l10n.chatbotConversationFilterTankLabel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '__all__',
                          child: Text(l10n.chatbotAllTanksOption),
                        ),
                        DropdownMenuItem(
                          value: '__none__',
                          child: Text(l10n.chatbotNoTankOption),
                        ),
                        ...tanks.map(
                          (tank) => DropdownMenuItem(
                            value: tank.id,
                            child: Text(tank.name),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setSheetState(() => selectedFilter = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (conversations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            l10n.chatbotNoConversationsForFilter,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.5,
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: conversations.length,
                          itemBuilder: (context, index) {
                            final conversation = conversations[index];
                            final isActive =
                                activeConversation?.id == conversation.id;
                            return ListTile(
                              title: Text(conversation.name),
                              subtitle: Text(
                                tankNameFor(conversation.tankId),
                              ),
                              leading: Icon(
                                isActive
                                    ? Icons.chat_bubble
                                    : Icons.chat_bubble_outline,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: l10n.delete,
                                onPressed: () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(l10n.delete),
                                      content: Text(
                                        l10n.chatbotDeleteConversationConfirm,
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: Text(l10n.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: Text(l10n.delete),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed != true) return;
                                  await chatNotifier.deleteConversation(
                                    conversation.id,
                                  );
                                  setSheetState(() {});
                                  if (context.mounted) {
                                    AnalyticsService.logFeatureUsed(
                                      featureName: 'chat_conversation_deleted',
                                      parameters: {
                                        'had_tank':
                                            (conversation.tankId != null)
                                                .toString(),
                                      },
                                    );
                                  }
                                },
                              ),
                              onTap: () async {
                                await chatNotifier.switchConversation(
                                  conversation.id,
                                );
                                if (context.mounted) {
                                  AnalyticsService.logFeatureUsed(
                                    featureName: 'chat_conversation_loaded',
                                    parameters: {
                                      'has_tank':
                                          (conversation.tankId != null)
                                              .toString(),
                                    },
                                  );
                                  Navigator.pop(context);
                                }
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final chatNotifier = ref.read(chatProvider.notifier);

    ref.listen(chatProvider, (previous, next) {
      chatNotifier.schedulePersistActiveConversation();
      final newMessages = next.messages;
      if (newMessages.isNotEmpty) {
        final last = newMessages.last;
        // Show the modern AI error dialog when a new error message is added.
        if (last.isError && !next.isLoading) {
          final prevCount = previous?.messages.length ?? 0;
          final isNewMessage = next.messages.length > prevCount;
          if (isNewMessage) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                // Choose the appropriate retry callback.
                VoidCallback? retryCallback;
                if (last.isRetryable) {
                  if (last.photoBytes != null) {
                    retryCallback = () => ref
                        .read(chatProvider.notifier)
                        .regeneratePhotoAnalysis();
                  } else if (last.originalMessage != null) {
                    retryCallback = () => ref
                        .read(chatProvider.notifier)
                        .retryMessage(last.originalMessage!);
                  }
                }
                showAiErrorDialog(
                  context,
                  errorMessage: last.text,
                  isApiKeyError: last.isApiKeyError,
                  isRetryable: last.isRetryable,
                  isRateLimitError: last.isRateLimitError,
                  isQuotaError: last.isQuotaError,
                  isNetworkError: last.isNetworkError,
                  isAnonymousUser:
                      ref
                          .read(authStateProvider)
                          .asData
                          ?.value
                          ?.isAnonymous ??
                      false,
                  onRetry: !last.isRateLimitError ? retryCallback : null,
                );
              }
            });
          }
        }
        if (last.analysisResult != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AnalysisResultScreen(result: last.analysisResult!),
                ),
              );
            }
          });
        } else if (last.automationScript != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AutomationScriptResultScreen(
                    script: last.automationScript!,
                  ),
                ),
              );
            }
          });
        } else if (last.photoAnalysisResult != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PhotoAnalysisResultScreen(
                    result: last.photoAnalysisResult!,
                    photoBytes: last.photoBytes,
                  ),
                ),
              );
            }
          });
        }
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_showScrollButton && _scrollController.hasClients) {
          _scrollToBottom();
        }
      });
    });

    final l10n = AppLocalizations.of(context)!;
    return MainLayout(
      title: l10n.aiChatbot,
      bottomNavigationBar: const AdBanner(),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.aiChatbot,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: l10n.chatbotConversationsTitle,
                    onSelected: (value) {
                      if (value == 'new_empty') {
                        _showCreateConversationDialog(
                          copyCurrentMessages: false,
                        );
                      } else if (value == 'save_copy') {
                        _showCreateConversationDialog(
                          copyCurrentMessages: true,
                        );
                      } else if (value == 'manage') {
                        _openConversationManager();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'manage',
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(l10n.chatbotManageConversations),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'save_copy',
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(l10n.chatbotSaveConversationCopy),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'new_empty',
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(l10n.chatbotNewConversation),
                            ),
                          ],
                        ),
                      ),
                    ],
                    icon: const Icon(Icons.forum_outlined),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                            itemCount: chatState.messages.length,
                            itemBuilder: (context, index) {
                              final item = chatState.messages[index];
                              if (item.isAd) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  child: NativeAdWidget(),
                                );
                              }
                              return MessageBubble(
                                isUser: item.isUser,
                                text: item.text,
                                followUpQuestions: item.followUpQuestions,
                                analysisResult: item.analysisResult,
                                automationScript: item.automationScript,
                                photoAnalysisResult: item.photoAnalysisResult,
                                fishInfoResult: item.fishInfoResult,
                                photoBytes: item.photoBytes,
                                isError: item.isError,
                                isRetryable: item.isRetryable,
                                isApiKeyError: item.isApiKeyError,
                                isQuotaError: item.isQuotaError,
                                originalMessage: item.originalMessage,
                              );
                            },
                          ),
                          if (_expandedMenu != null)
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _expandedMenu = null),
                                child: Container(color: Colors.transparent),
                              ),
                            ),
                          if (_showScrollButton)
                            Positioned(
                              bottom: 12,
                              right: 16,
                              child: FloatingActionButton.small(
                                onPressed: _scrollToBottom,
                                tooltip: l10n.viewSection,
                                child: const Icon(Icons.arrow_downward_rounded),
                              ),
                            ),
                        ],
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight,
                      ),
                      child: SingleChildScrollView(
                        reverse: true,
                        child: _composer(chatState, constraints.maxHeight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer(ChatState chatState, double availableHeight) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final focused = _inputFocusNode.hasFocus;
    final loading = chatState.isLoading;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      ref.read(chatProvider.notifier).cancel();
                    },
                    child: Text(l10n.cancel),
                  ),
                ],
              ),
            ),
          AbsorbPointer(
            absorbing: loading,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: availableHeight * 0.3),
              child: SingleChildScrollView(child: _suggestionMenu(context)),
            ),
          ),
          AbsorbPointer(
            absorbing: loading,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: focused ? cs.primary : cs.outlineVariant,
                          width: focused ? 2 : 1,
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: availableHeight > 80
                              ? availableHeight - 24
                              : 56,
                        ),
                        child: TextField(
                          controller: _inputController,
                          focusNode: _inputFocusNode,
                          minLines: 1,
                          maxLines: 6,
                          textInputAction: TextInputAction.newline,
                          decoration: InputDecoration(
                            hintText: l10n.askAIFollowUpHint,
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                              color: cs.onSurface.withOpacity(0.45),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _sendCurrentMessage(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _AnimatedSendButton(
                    controller: _sendIconController,
                    onPressed: _sendCurrentMessage,
                    disabled: _sending || loading,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionMenu(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final expanded = _expandedMenu != null;

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              MiniAIChip(
                label: l10n.aquarium,
                icon: Icons.bubble_chart_outlined,
                iconOnly: true,
                tooltip: l10n.aquarium,
                selected: _expandedMenu == 'aquarium',
                onTap: () {
                  setState(() {
                    _expandedMenu = _expandedMenu == 'aquarium'
                        ? null
                        : 'aquarium';
                  });
                },
              ),
              MiniAIChip(
                label: l10n.aquaPi,
                // Simply provide the image. The chip will color it automatically.
                customIcon: Image.asset(
                  'assets/images/system/AquaPiLogo300.png',
                  height: 24,
                  width: 24,
                ),
                iconOnly: true,
                tooltip: l10n.aquaPi,
                selected: _expandedMenu == 'aquapi',
                onTap: () {
                  setState(() {
                    _expandedMenu = _expandedMenu == 'aquapi' ? null : 'aquapi';
                  });
                },
              ),
              MiniAIChip(
                label: l10n.aiTools,
                icon: Icons.science_outlined,
                iconOnly: true,
                tooltip: l10n.aiTools,
                selected: _expandedMenu == 'ai_tools',
                onTap: () {
                  setState(() {
                    _expandedMenu = _expandedMenu == 'ai_tools'
                        ? null
                        : 'ai_tools';
                  });
                },
              ),
            ],
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(
                bottom: 6,
                top: 4,
                left: 12,
                right: 12,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: cs.primary.withOpacity(0.25),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      _menuTitle(
                        _getMenuTitle(_expandedMenu!, context),
                        context,
                      ),
                      const SizedBox(height: 8),
                      _menuContent(_expandedMenu!, context),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getMenuTitle(String menu, BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (menu) {
      case 'aquarium':
        return l10n.aquarium;
      case 'aquapi':
        return l10n.aquaPi;
      case 'ai_tools':
        return l10n.aiTools;
      default:
        return '';
    }
  }

  Widget _menuTitle(String title, BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _menuContent(String menu, BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (menu) {
      case 'aquarium':
        return _suggestionChips([
          l10n.chatSuggestionCycleAquarium,
          l10n.chatSuggestionBeginnerFish,
          l10n.chatSuggestionWaterChange,
        ]);
      case 'aquapi':
        return _suggestionChips([
          l10n.chatSuggestionWhatIsAquaPi,
          l10n.chatSuggestionCompareApexNeptune,
          l10n.chatSuggestionAquaPiMonitor,
          l10n.chatSuggestionOwnSensors,
        ]);
      case 'ai_tools':
        return _toolButtons(context);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _suggestionChips(List<String> questions) {
    final chatNotifier = ref.read(chatProvider.notifier);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: questions.map((q) {
        return MiniAIChip(
          label: q,
          dense: true,
          onTap: () {
            // Log suggested question usage with safer parameters
            final questionText = q.length > 100 ? q.substring(0, 100) : q;
            AnalyticsService.logFeatureUsed(
              featureName: 'suggested_question',
              parameters: {
                'question_text': questionText,
                'question_length': q.length,
                'menu_type': _expandedMenu ?? 'unknown',
              },
            );
            AnalyticsService.logUserEngagement(
              engagementType: 'suggested_question_click',
              content: questionText,
            );

            chatNotifier.sendMessage(q);
            setState(() => _expandedMenu = null);
          },
        );
      }).toList(),
    );
  }

  Widget _toolButtons(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        MiniAIChip(
          label: l10n.waterAnalysis,
          icon: Icons.water_drop_outlined,
          customGradient: LinearGradient(
            colors: [Colors.blue.shade400, Colors.teal.shade300],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const WaterParameterAnalysisScreen(),
              ),
            );
            setState(() => _expandedMenu = null);
          },
        ),
        MiniAIChip(
          label: l10n.automationScript,
          icon: Icons.code_outlined,
          customGradient: LinearGradient(
            colors: [Colors.purple.shade400, Colors.indigo.shade300],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AutomationScriptScreen()),
            );
            setState(() => _expandedMenu = null);
          },
        ),
        MiniAIChip(
          label: l10n.fishInfo,
          icon: Icons.manage_search_outlined,
          customGradient: LinearGradient(
            colors: [Colors.green.shade400, Colors.teal.shade400],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FishInfoScreen()),
            );
            setState(() => _expandedMenu = null);
          },
        ),
        MiniAIChip(
          label: l10n.photoAnalyzer,
          icon: Icons.camera_alt_outlined,
          customGradient: LinearGradient(
            colors: [
              Colors.deepOrange.shade400,
              const Color.fromARGB(255, 160, 88, 6),
            ],
          ),
          onTap: () {
            // Already in chatbot; just open analyzer
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PhotoAnalysisScreen()),
            );
            setState(() => _expandedMenu = null);
          },
        ),
      ],
    );
  }
}

class _AnimatedSendButton extends StatefulWidget {
  final AnimationController controller;
  final VoidCallback onPressed;
  final bool disabled;

  const _AnimatedSendButton({
    required this.controller,
    required this.onPressed,
    required this.disabled,
  });

  @override
  State<_AnimatedSendButton> createState() => _AnimatedSendButtonState();
}

class _AnimatedSendButtonState extends State<_AnimatedSendButton> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [cs.primary, cs.secondary, cs.tertiary],
    );

    final scale = _pressed
        ? 0.9
        : _hover
        ? 1.08
        : 1.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _pressed = false;
      }),
      child: Tooltip(
        message: AppLocalizations.of(context)!.askAI,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTapDown: (_) {
            if (!widget.disabled) setState(() => _pressed = true);
          },
          onTapUp: (_) {
            if (!widget.disabled) setState(() => _pressed = false);
          },
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.disabled ? null : widget.onPressed,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 200),
            scale: scale,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 240),
              opacity: widget.disabled ? 0.55 : 1.0,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: gradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: cs.primary.withOpacity(0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: widget.disabled
                        ? SizedBox(
                            key: const ValueKey('progress'),
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation(cs.onPrimary),
                            ),
                          )
                        : RotationTransition(
                            key: const ValueKey('icon'),
                            turns: Tween<double>(begin: 0, end: 1).animate(
                              CurvedAnimation(
                                parent: widget.controller,
                                curve: Curves.elasticOut,
                              ),
                            ),
                            child: Icon(
                              Icons.send_rounded,
                              color: cs.onPrimary,
                              size: 26,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MessageBubble extends ConsumerWidget {
  final bool isUser;
  final String text;
  final List<String>? followUpQuestions;
  final WaterAnalysisResult? analysisResult;
  final AutomationScript? automationScript;
  final PhotoAnalysisResult? photoAnalysisResult;
  final FishInfoResult? fishInfoResult;
  final Uint8List? photoBytes;
  final bool isError;
  final bool isRetryable;
  final bool isApiKeyError;
  final bool isQuotaError;
  final String? originalMessage;

  const MessageBubble({
    super.key,
    required this.isUser,
    required this.text,
    this.followUpQuestions,
    this.analysisResult,
    this.automationScript,
    this.photoAnalysisResult,
    this.fishInfoResult,
    this.photoBytes,
    this.isError = false,
    this.isRetryable = false,
    this.isApiKeyError = false,
    this.isQuotaError = false,
    this.originalMessage,
  });

  void _openImage(BuildContext context) {
    if (photoBytes == null) return;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Scaffold(
            backgroundColor: Colors.black.withOpacity(0.95),
            body: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      maxScale: 5,
                      child: Image.memory(
                        photoBytes!,
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 64,
                                color: Colors.white54,
                              ),
                            ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final bubbleColor = isUser ? cs.primaryContainer : cs.surfaceContainerLow;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              if (!isUser)
                CircleAvatar(
                  backgroundColor: isError
                      ? cs.error.withOpacity(0.15)
                      : cs.primary.withOpacity(0.15),
                  child: isError
                      ? Icon(Icons.error_outline, color: cs.error)
                      : Image.asset('assets/images/system/AquaAi Logo.png'),
                ),
              if (!isUser) const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      isUser
                          ? l10n.chatbotYou
                          : isError
                          ? l10n.chatbotAIError(l10n.appTitle)
                          : l10n.appTitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: isError ? cs.error : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 680),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isUser ? 18 : 4),
                          bottomRight: Radius.circular(isUser ? 4 : 18),
                        ),
                        border: Border.all(
                          color: isError
                              ? cs.error.withOpacity(0.5)
                              : cs.outlineVariant.withOpacity(0.25),
                          width: isError ? 1.2 : 0.6,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarkdownBody(
                            selectable: true,
                            data: text,
                            onTapLink: (text, href, title) {
                              if (href != null) launchUrl(Uri.parse(href));
                            },
                          ),
                          if (photoBytes != null) ...[
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => _openImage(context),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Stack(
                                  children: [
                                    Image.memory(
                                      photoBytes!,
                                      height: 120,
                                      width: 180,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const SizedBox(
                                                height: 120,
                                                width: 180,
                                                child: Center(
                                                  child: Icon(
                                                    Icons.broken_image_outlined,
                                                    size: 40,
                                                  ),
                                                ),
                                              ),
                                    ),
                                    Positioned(
                                      bottom: 4,
                                      right: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.zoom_in,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              l10n.viewSection,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isUser && !isError)
            Padding(
              padding: const EdgeInsets.only(top: 2.0, left: 48.0),
              child: IconButton(
                icon: const Icon(Icons.share_outlined, size: 16),
                onPressed: () => shareChatResponse(text),
                tooltip: l10n.profileShare,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ),
          if (isError && isRetryable)
            _RetryButton(
              onTap: () {
                if (photoBytes != null) {
                  ref.read(chatProvider.notifier).regeneratePhotoAnalysis();
                } else if (originalMessage != null) {
                  ref
                      .read(chatProvider.notifier)
                      .retryMessage(originalMessage!);
                }
              },
            ),
          if (isError && (isApiKeyError || isQuotaError))
            _SettingsButton(
              onTap: () => Navigator.of(context).pushNamed('/settings'),
            ),
          if (analysisResult != null)
            _ResultButton(
              label: l10n.viewAnalysis,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AnalysisResultScreen(result: analysisResult!),
                  ),
                );
              },
            ),
          if (automationScript != null)
            _ResultButton(
              label: l10n.viewScript,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AutomationScriptResultScreen(script: automationScript!),
                  ),
                );
              },
            ),
          if (photoAnalysisResult != null)
            _ResultButton(
              label: l10n.viewPhotoAnalysis,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PhotoAnalysisResultScreen(
                      result: photoAnalysisResult!,
                      photoBytes: photoBytes,
                    ),
                  ),
                );
              },
            ),
          if (fishInfoResult != null)
            _ResultButton(
              label: l10n.viewFishInfo,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        FishInfoResultScreen(result: fishInfoResult!),
                  ),
                );
              },
            ),
          if (followUpQuestions != null && followUpQuestions!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0, left: 48.0),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: followUpQuestions!.map((q) {
                  return MiniAIChip(
                    label: q,
                    dense: true,
                    onTap: () {
                      // Log follow-up question usage with safer parameters
                      final questionText = q.length > 100
                          ? q.substring(0, 100)
                          : q;
                      AnalyticsService.logFeatureUsed(
                        featureName: 'followup_question',
                        parameters: {
                          'question_text': questionText,
                          'question_length': q.length,
                        },
                      );
                      AnalyticsService.logUserEngagement(
                        engagementType: 'followup_question_click',
                        content: questionText,
                      );

                      ref.read(chatProvider.notifier).sendMessage(q);
                    },
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _RetryButton extends StatefulWidget {
  final VoidCallback onTap;

  const _RetryButton({required this.onTap});

  @override
  State<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<_RetryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, left: 48.0),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: cs.error,
            borderRadius: BorderRadius.circular(28),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: cs.error.withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          transform: Matrix4.identity()..scale(_pressed ? 0.94 : 1.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded, size: 18, color: cs.onError),
              const SizedBox(width: 8),
              Text(
                l10n.retry,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cs.onError,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsButton extends StatefulWidget {
  final VoidCallback onTap;

  const _SettingsButton({required this.onTap});

  @override
  State<_SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<_SettingsButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, left: 48.0),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(28),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: cs.primary.withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          transform: Matrix4.identity()..scale(_pressed ? 0.94 : 1.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.settings_outlined, size: 18, color: cs.onPrimary),
              const SizedBox(width: 8),
              Text(
                l10n.aiProviderSettings,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _ResultButton({required this.label, required this.onTap});

  @override
  State<_ResultButton> createState() => _ResultButtonState();
}

class _ResultButtonState extends State<_ResultButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, left: 48.0),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary, cs.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: cs.primary.withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          transform: Matrix4.identity()..scale(_pressed ? 0.94 : 1.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.visibility_rounded, size: 18, color: cs.onPrimary),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
