// ignore_for_file: use_build_context_synchronously

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';
import '../providers/community_provider.dart';
import '../services/analytics_service.dart';
import '../services/community_service.dart';
import '../theme_colors.dart';
import '../utils/storage_image_utils.dart';
import '../screens/full_screen_image_screen.dart';
import '../widgets/comment_tile.dart';
import '../widgets/adaptive_navigation_shell.dart';
import '../widgets/post_card.dart';

class CommunityPostScreen extends ConsumerStatefulWidget {
  final CommunityPost post;

  const CommunityPostScreen({super.key, required this.post});

  @override
  ConsumerState<CommunityPostScreen> createState() =>
      _CommunityPostScreenState();
}

class _CommunityPostScreenState extends ConsumerState<CommunityPostScreen> {
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;
  int _likes = 0;
  bool _isLiked = false;
  bool _likeLoading = false;
  bool _likeInteracted = false;
  bool _isBookmarked = false;
  bool _bookmarkLoading = false;
  ProviderSubscription<AsyncValue<User?>>? _authStateSub;
  String _activeAuthUserId = '';
  Future<String>? _resolvedPostImageUrl;
  Future<String>? _resolvedAvatarUrl;

  // Tracks which inhabitant chip indices are tapped-open.
  final Set<int> _expandedInhabitants = {};

  @override
  void initState() {
    super.initState();
    AnalyticsService.logScreenView(screenName: 'community_post_screen');
    _likes = widget.post.likes;
    final currentUserId = ref.read(authStateProvider).asData?.value?.uid ?? '';
    _activeAuthUserId = currentUserId;
    _authStateSub = ref.listenManual<AsyncValue<User?>>(
      authStateProvider,
      (previous, next) {
        final previousUserId = previous?.asData?.value?.uid ?? '';
        final nextUserId = next.asData?.value?.uid ?? '';
        if (previousUserId == nextUserId) return;
        _activeAuthUserId = nextUserId;
        if (!mounted) return;
        if (nextUserId.isEmpty) {
          setState(() {
            _isLiked = false;
            _isBookmarked = false;
            _likeInteracted = false;
            _likes = widget.post.likes;
          });
          return;
        }
        _loadLikeStatus(nextUserId);
        _loadBookmarkStatus(nextUserId);
      },
    );
    if (currentUserId.isNotEmpty) {
      _loadLikeStatus(currentUserId);
      _loadBookmarkStatus(currentUserId);
    }
    if (widget.post.imageUrl != null) {
      _resolvedPostImageUrl = resolveResizedStorageUrl(widget.post.imageUrl!);
    }
    if (widget.post.avatarUrl != null) {
      _resolvedAvatarUrl = resolveResizedStorageUrl(widget.post.avatarUrl!);
    }
  }

  @override
  void dispose() {
    _authStateSub?.close();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadLikeStatus([String? userId]) async {
    final currentUserId =
        userId ?? ref.read(authStateProvider).asData?.value?.uid ?? '';
    if (currentUserId.isEmpty) return;
    final liked = await CommunityService.hasLiked(widget.post.id);
    final latestLikeCount = await CommunityService.getPostLikeCount(
      widget.post.id,
    );
    if (_activeAuthUserId != currentUserId) return;
    if (mounted) {
      setState(() {
        _isLiked = liked;
        if (!_likeInteracted) {
          _likes = latestLikeCount;
        }
      });
    }
  }

  Future<void> _handleLike(String currentUserId) async {
    if (_likeLoading || currentUserId.isEmpty) return;
    final wasLiked = _isLiked;
    final prevLikes = _likes;
    setState(() {
      _likeInteracted = true;
      _likeLoading = true;
      _isLiked = !_isLiked;
      final delta = _isLiked ? 1 : -1;
      _likes = (_likes + delta).clamp(0, 2147483647);
    });
    final success = await CommunityService.toggleLike(widget.post.id);
    if (mounted) {
      setState(() {
        _likeLoading = false;
        if (!success) {
          _isLiked = wasLiked;
          _likes = prevLikes;
        }
      });
      if (success) {
        AnalyticsService.logCommunityAction(
          action: _isLiked ? 'post_liked' : 'post_unliked',
          additionalData: {'post_type': widget.post.type.value},
        );
      }
    }
  }

  Future<void> _loadBookmarkStatus([String? userId]) async {
    final currentUserId =
        userId ?? ref.read(authStateProvider).asData?.value?.uid ?? '';
    if (currentUserId.isEmpty) return;
    final bookmarked = await CommunityService.hasBookmarked(widget.post.id);
    if (_activeAuthUserId != currentUserId) return;
    if (mounted) {
      setState(() => _isBookmarked = bookmarked);
    }
  }

  Future<void> _handleBookmark(String currentUserId) async {
    if (_bookmarkLoading || currentUserId.isEmpty) return;
    final prev = _isBookmarked;
    setState(() {
      _bookmarkLoading = true;
      _isBookmarked = !_isBookmarked;
    });
    final result = await CommunityService.toggleBookmark(widget.post.id);
    if (mounted) {
      setState(() {
        _bookmarkLoading = false;
        if (result == null) _isBookmarked = prev;
      });
      if (result != null) {
        AnalyticsService.logCommunityAction(
          action: result ? 'post_bookmarked' : 'post_unbookmarked',
          additionalData: {'post_type': widget.post.type.value},
        );
      }
    }
  }

  Future<void> _submitComment(AppLocalizations l10n) async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmitting = true);
    final comment = await CommunityService.createComment(
      postId: widget.post.id,
      body: text,
      postOwnerId: widget.post.userId,
      postTitle: widget.post.title,
      postType: widget.post.type,
    );
    if (mounted) {
      setState(() => _isSubmitting = false);
      if (comment != null) {
        _commentController.clear();
        AnalyticsService.logCommunityAction(
          action: 'comment_created',
          additionalData: {'post_type': widget.post.type.value},
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.communityCommentError)));
      }
    }
  }

  Future<void> _editComment(CommunityComment comment) async {
    final authState = ref.read(authStateProvider);
    final currentUserId = authState.asData?.value?.uid ?? '';
    if (currentUserId != comment.userId) return;

    final l10n = AppLocalizations.of(context)!;
    final screenContext = context;
    AnalyticsService.logCommunityAction(
      action: 'comment_edit_started',
      additionalData: {'post_type': widget.post.type.value},
    );

    final controller = TextEditingController(text: comment.body);
    try {
      final updated = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          var isSaving = false;

          return StatefulBuilder(
            builder: (_, setDialogState) {
              Future<void> submit() async {
                final nextBody = controller.text.trim();
                if (isSaving || nextBody.isEmpty) return;
                if (nextBody == comment.body.trim()) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  Navigator.of(dialogContext).pop(false);
                  return;
                }

                setDialogState(() => isSaving = true);
                final success = await CommunityService.updateComment(
                  postId: widget.post.id,
                  comment: comment,
                  body: nextBody,
                );

                if (!dialogContext.mounted) return;
                if (success) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  Navigator.of(dialogContext).pop(true);
                  return;
                }

                setDialogState(() => isSaving = false);
                if (!mounted) return;
                ScaffoldMessenger.of(screenContext).showSnackBar(
                  SnackBar(content: Text(l10n.communityEditCommentError)),
                );
              }

              return AlertDialog(
                title: Text(l10n.communityEditComment),
                content: TextField(
                  controller: controller,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    hintText: l10n.communityAddComment,
                    border: const OutlineInputBorder(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            Navigator.of(dialogContext).pop(false);
                          },
                    child: Text(l10n.cancel),
                  ),
                  TextButton(
                    onPressed: isSaving ? null : submit,
                    child: isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.save),
                  ),
                ],
              );
            },
          );
        },
      );

      if (updated == true && mounted) {
        ScaffoldMessenger.of(screenContext).showSnackBar(
          SnackBar(content: Text(l10n.communityCommentEdited)),
        );
        AnalyticsService.logCommunityAction(
          action: 'comment_edited',
          additionalData: {'post_type': widget.post.type.value},
        );
      }
    } finally {
      controller.dispose();
    }
  }

  Future<void> _deleteComment(CommunityComment comment) async {
    final authState = ref.read(authStateProvider);
    final currentUserId = authState.asData?.value?.uid ?? '';
    if (currentUserId != comment.userId) return;

    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.communityDeleteComment),
        content: Text(l10n.communityDeleteCommentConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.delete,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await CommunityService.deleteComment(widget.post.id, comment);
    AnalyticsService.logCommunityAction(
      action: 'comment_deleted',
      additionalData: {'post_type': widget.post.type.value},
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final currentUserId = authState.asData?.value?.uid ?? '';
    final commentsAsync = ref.watch(
      communityCommentsStreamProvider(widget.post.id),
    );
    final liveCommentCount = commentsAsync.asData?.value.length;
    final isFounder = widget.post.isFounderPost;
    final isTankShowcase = widget.post.type == PostType.tankShowcase;

    return Scaffold(
      bottomNavigationBar: navigationClearanceBar(context),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: Text(l10n.communityPostDetail)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                // ── Hero / header image ──────────────────────────────────
                if (widget.post.imageUrl != null)
                  _buildImageHeader(context, l10n, isTankShowcase, isFounder),
                // ── Post content ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Author row — only shown when there is no hero
                      // (for tank showcase the author is overlaid on the image)
                      if (!isTankShowcase || widget.post.imageUrl == null)
                        _buildAuthorRow(context, l10n, isFounder),
                      if (!isTankShowcase || widget.post.imageUrl == null)
                        const SizedBox(height: 16),
                      // Title
                      Text(
                        widget.post.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      // Body
                      Text(
                        widget.post.body,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      // Tank info — expanded section, main focus for showcase
                      if (widget.post.tankInfo != null &&
                          widget.post.tankInfo!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildTankInfo(context, l10n, widget.post.tankInfo!),
                      ],
                      // Signature footer — always at the bottom of post content
                      if (widget.post.postSignature != null &&
                          widget.post.postSignature!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        PostSignatureFooter(sig: widget.post.postSignature!),
                      ],
                      const SizedBox(height: 16),
                      Divider(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      _buildEngagementRow(
                        context,
                        currentUserId,
                        liveCommentCount,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.communityComments,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                // Comments list
                commentsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.communityLoadError),
                  ),
                  data: (comments) {
                    if (comments.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          l10n.communityNoComments,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      );
                    }
                    return Column(
                      children: comments.map((c) {
                        return CommentTile(
                          comment: c,
                          currentUserId: currentUserId,
                          onEdit: () => _editComment(c),
                          onDelete: () => _deleteComment(c),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          // Comment input bar
          _buildCommentBar(context, l10n, currentUserId),
        ],
      ),
    );
  }

  /// Full-width image header.  For Tank Showcase posts this is a 320 px hero
  /// with a gradient scrim and the author row overlaid at the bottom.
  /// For all other post types this is a plain 240 px cover image followed by
  /// the author row in the body section.
  Widget _buildImageHeader(
    BuildContext context,
    AppLocalizations l10n,
    bool isTankShowcase,
    bool isFounder,
  ) {
    final theme = Theme.of(context);
    final height = isTankShowcase ? 320.0 : 240.0;
    final heroTag = 'post_image_${widget.post.id}';

    void openFullScreen() {
      final url = widget.post.imageUrl;
      if (url == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              FullScreenImageScreen(imageUrl: url, heroTag: heroTag),
        ),
      );
    }

    final image = GestureDetector(
      onTap: openFullScreen,
      child: FutureBuilder<String>(
        future: _resolvedPostImageUrl,
        builder: (_, snap) => Hero(
          tag: heroTag,
          child: CachedNetworkImage(
            imageUrl: snap.data ?? widget.post.imageUrl!,
            width: double.infinity,
            height: height,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(
              height: height,
              color: theme.colorScheme.surfaceContainerHighest,
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (_, _, _) => const SizedBox(),
          ),
        ),
      ),
    );

    if (!isTankShowcase) return image;

    // Tank Showcase: hero with gradient + author overlay
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          image,
          // Gradient scrim
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.4, 1.0],
              ),
            ),
          ),
          // Author row overlaid at the bottom
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Row(
              children: [
                _buildAvatar(context),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.post.displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                shadows: [
                                  Shadow(blurRadius: 4, color: Colors.black54),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isFounder) ...[
                            const SizedBox(width: 4),
                            Tooltip(
                              message: l10n.founderAquaristTitle,
                              child: Icon(
                                Icons.diamond,
                                size: 14,
                                color: AquaThemeColors.founderColor(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        _formatDate(widget.post.createdAt),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black54),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Standalone author row used for non-showcase posts (below the image).
  Widget _buildAuthorRow(
    BuildContext context,
    AppLocalizations l10n,
    bool isFounder,
  ) {
    return Row(
      children: [
        _buildAvatar(context),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.post.displayName,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isFounder) ...[
                    const SizedBox(width: 4),
                    Tooltip(
                      message: l10n.founderAquaristTitle,
                      child: Icon(
                        Icons.diamond,
                        size: 14,
                        color: AquaThemeColors.founderColor(context),
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                _formatDate(widget.post.createdAt),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.post.avatarUrl != null) {
      return FutureBuilder<String>(
        future: _resolvedAvatarUrl,
        builder: (_, snap) => CircleAvatar(
          radius: 20,
          backgroundImage: CachedNetworkImageProvider(
            snap.data ?? widget.post.avatarUrl!,
          ),
          backgroundColor: theme.colorScheme.primaryContainer,
        ),
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Text(
        widget.post.displayName.isNotEmpty
            ? widget.post.displayName[0].toUpperCase()
            : 'A',
        style: TextStyle(
          color: theme.colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTankInfo(
    BuildContext context,
    AppLocalizations l10n,
    Map<String, dynamic> info,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Map raw Firestore keys to icon + label pairs.
    final fields = <_TankField>[];
    if (info['name'] != null) {
      fields.add(
        _TankField(
          Icons.water_drop_outlined,
          l10n.communityTankFieldName,
          '${info['name']}',
        ),
      );
    }
    if (info['type'] != null) {
      fields.add(
        _TankField(
          Icons.category_outlined,
          l10n.communityTankFieldType,
          '${info['type']}',
        ),
      );
    }
    if (info['sizeGallons'] != null) {
      fields.add(
        _TankField(
          Icons.straighten,
          l10n.communityTankFieldSize,
          '${info['sizeGallons']} gal',
        ),
      );
    } else if (info['sizeLiters'] != null) {
      fields.add(
        _TankField(
          Icons.straighten,
          l10n.communityTankFieldSize,
          '${info['sizeLiters']} L',
        ),
      );
    }

    // Parse detailed inhabitant list (stored since the new post format).
    final rawList = info['inhabitantsList'];
    final List<Map<String, dynamic>> inhabitantsList = rawList is List
        ? rawList.whereType<Map<String, dynamic>>().toList()
        : [];
    final totalInhabitants = inhabitantsList.fold<int>(
      0,
      (sum, inh) => sum + ((inh['quantity'] as int?) ?? 1),
    );

    // Fall back to simple count if no detailed list is available.
    if (inhabitantsList.isEmpty && info['inhabitants'] != null) {
      fields.add(
        _TankField(
          Icons.set_meal_outlined,
          l10n.communityTankFieldInhabitants,
          '${info['inhabitants']}',
        ),
      );
    }

    if (fields.isEmpty && inhabitantsList.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withOpacity(0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.secondary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(Icons.water, size: 18, color: cs.secondary),
                const SizedBox(width: 8),
                Text(
                  l10n.communityTankInfo,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: cs.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: cs.secondary.withOpacity(0.2)),
          // Field rows (name, type, size)
          if (fields.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Wrap(
                spacing: 16,
                runSpacing: 10,
                children: fields
                    .map((f) => _buildTankField(context, f))
                    .toList(),
              ),
            ),
          // Detailed inhabitants section
          if (inhabitantsList.isNotEmpty) ...[
            if (fields.isNotEmpty)
              Divider(height: 1, color: cs.secondary.withOpacity(0.15)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Row(
                children: [
                  Icon(Icons.set_meal_outlined, size: 15, color: cs.secondary),
                  const SizedBox(width: 6),
                  Text(
                    l10n.communityTankFieldInhabitants,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSecondaryContainer.withOpacity(0.65),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Total inhabitants count badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: cs.secondary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$totalInhabitants',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: inhabitantsList
                    .asMap()
                    .entries
                    .map((e) => _buildInhabitantChip(context, e.value, e.key))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Renders a compact avatar + name + quantity chip for one inhabitant.
  /// Tapping the chip toggles an expanded view that also shows the species name.
  Widget _buildInhabitantChip(
    BuildContext context,
    Map<String, dynamic> inh,
    int index,
  ) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = (inh['name'] as String?)?.isNotEmpty == true
        ? inh['name'] as String
        : (inh['fishUnit'] as String?)?.isNotEmpty == true
        ? inh['fishUnit'] as String
        : '?';
    final species = (inh['fishUnit'] as String?)?.isNotEmpty == true
        ? inh['fishUnit'] as String
        : null;
    final qty = inh['quantity'] as int? ?? 1;
    final imageUrl = inh['imageUrl'] as String?;
    final isExpanded = _expandedInhabitants.contains(index);
    // Only show species row when it differs from the display name.
    final showSpecies = isExpanded && species != null && species != name;

    return GestureDetector(
      onTap: () => setState(() {
        if (isExpanded) {
          _expandedInhabitants.remove(index);
        } else {
          _expandedInhabitants.add(index);
        }
      }),
      child: SizedBox(
        width: 88,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isExpanded
                ? cs.secondaryContainer.withOpacity(0.8)
                : cs.surfaceContainerHighest.withOpacity(0.6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isExpanded
                  ? cs.secondary.withOpacity(0.55)
                  : cs.outlineVariant.withOpacity(0.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(9),
                ),
                child: imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        width: 88,
                        height: 56,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => _inhabitantPlaceholder(cs),
                      )
                    : _inhabitantPlaceholder(cs),
              ),
              // Name + optional species + qty
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: tt.labelSmall?.copyWith(
                        fontSize: 10,
                        color: cs.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (showSpecies) ...[
                      const SizedBox(height: 2),
                      Text(
                        species,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: tt.labelSmall?.copyWith(
                          fontSize: 9,
                          color: cs.secondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    Text(
                      '×$qty',
                      style: tt.labelSmall?.copyWith(
                        fontSize: 10,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inhabitantPlaceholder(ColorScheme cs) {
    return Container(
      width: 88,
      height: 56,
      color: cs.secondaryContainer,
      child: Icon(Icons.set_meal_outlined, size: 22, color: cs.secondary),
    );
  }

  Widget _buildTankField(BuildContext context, _TankField field) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(field.icon, size: 16, color: cs.secondary),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              field.label,
              style: tt.labelSmall?.copyWith(
                color: cs.onSecondaryContainer.withOpacity(0.65),
                fontSize: 10,
              ),
            ),
            Text(
              field.value,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCommentBar(
    BuildContext context,
    AppLocalizations l10n,
    String currentUserId,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              enabled: currentUserId.isNotEmpty,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 1,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: currentUserId.isEmpty
                    ? l10n.communitySignInToComment
                    : l10n.communityAddComment,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _isSubmitting
              ? const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  onPressed: currentUserId.isEmpty
                      ? null
                      : () => _submitComment(l10n),
                  icon: const Icon(Icons.send),
                  color: theme.colorScheme.primary,
                ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildEngagementRow(
    BuildContext context,
    String currentUserId,
    int? liveCommentCount,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        InkWell(
          onTap: () => _handleLike(currentUserId),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                Icon(
                  _isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: _isLiked
                      ? Colors.red
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text('$_likes', style: theme.textTheme.labelSmall),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Icon(
          Icons.comment_outlined,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          '${CommunityService.resolvedCommentCount(
            storedCount: widget.post.commentCount,
            liveCount: liveCommentCount,
          )}',
          style: theme.textTheme.labelSmall,
        ),
        const Spacer(),
        if (currentUserId.isNotEmpty)
          InkWell(
            onTap: () => _handleBookmark(currentUserId),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(
                _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                size: 18,
                color: _isBookmarked
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Lightweight data holder for a single tank-info field row.
class _TankField {
  final IconData icon;
  final String label;
  final String value;

  const _TankField(this.icon, this.label, this.value);
}
