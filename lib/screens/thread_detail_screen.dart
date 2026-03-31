import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/post.dart';
import '../providers/thread_provider.dart';
import '../services/api_service.dart';
import '../utils/content_validator.dart';

/// Displays the detail view for a single thread, including the first-floor
/// post, a list of reply posts (with sub-posts), pagination controls,
/// like / delete actions, and a reply input bar at the bottom.
///
class ThreadDetailScreen extends StatefulWidget {
  const ThreadDetailScreen({super.key, required this.threadId});

  final int threadId;

  @override
  State<ThreadDetailScreen> createState() => _ThreadDetailScreenState();
}

class _ThreadDetailScreenState extends State<ThreadDetailScreen> {
  int _currentPage = 1;
  int _currentSort = 0;
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  Post? _replyTargetPost;
  bool _isSending = false;
  bool _isDeletingThread = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load on first frame so provider is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPage(1);
    });
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadPage(int page) async {
    setState(() => _currentPage = page);
    await context.read<ThreadProvider>().loadThreadDetail(
      widget.threadId,
      page: page,
      sort: _currentSort,
    );
  }

  Future<void> _refresh() async {
    await _loadPage(_currentPage);
  }

  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final validationError = validateTiebaContent(text);
    if (validationError != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validationError),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() => _isSending = true);
    final provider = context.read<ThreadProvider>();
    final replyTargetPost = _replyTargetPost;
    await provider.addComment(
      text,
      threadId: replyTargetPost == null ? widget.threadId : null,
      postId: replyTargetPost?.id,
    );
    setState(() => _isSending = false);

    if (provider.detailError == null) {
      _replyController.clear();
      _clearReplyTarget();
      _replyFocusNode.unfocus();
      // Reload current page to show the new reply.
      await _refresh();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.detailError!),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _changeSort(int sort) async {
    if (_currentSort == sort) return;
    setState(() {
      _currentSort = sort;
      _currentPage = 1;
    });
    await _loadPage(1);
  }

  void _startReplyToPost(Post post) {
    setState(() => _replyTargetPost = post);
    _replyFocusNode.requestFocus();
  }

  void _clearReplyTarget() {
    if (_replyTargetPost == null) return;
    setState(() => _replyTargetPost = null);
  }

  String _replyTargetLabel() {
    final content = _replyTargetPost?.content.trim() ?? '';
    if (content.isEmpty) return '回复楼中楼';
    final preview = content.length > 18
        ? '${content.substring(0, 18)}...'
        : content;
    return '回复楼中楼: $preview';
  }

  Future<void> _deleteThread() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除帖子'),
        content: const Text('确定要删除这个帖子吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingThread = true);
    final provider = context.read<ThreadProvider>();
    await provider.deleteThread(widget.threadId);
    if (!mounted) return;
    setState(() => _isDeletingThread = false);

    if (provider.error == null) {
      Navigator.of(context).pop();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(provider.error!),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Consumer<ThreadProvider>(
          builder: (context, provider, _) {
            final title = provider.threadDetail?.title ?? '帖子详情';
            return Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            );
          },
        ),
        actions: [
          IconButton(
            onPressed: _isDeletingThread ? null : _deleteThread,
            tooltip: '删除帖子',
            icon: _isDeletingThread
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline_rounded),
          ),
        ],
        scrolledUnderElevation: 1,
      ),
      body: Column(
        children: [
          // ── Main Content ───────────────────────────────────────────
          Expanded(
            child: Consumer<ThreadProvider>(
              builder: (context, provider, _) {
                // Loading
                if (provider.isLoadingDetail && provider.threadDetail == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Error
                if (provider.detailError != null &&
                    provider.threadDetail == null) {
                  return _DetailErrorView(
                    message: provider.detailError!,
                    onRetry: _refresh,
                  );
                }

                final detail = provider.threadDetail;
                if (detail == null) {
                  return const Center(child: Text('暂无内容'));
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // ── First Floor ────────────────────────────────
                      SliverToBoxAdapter(
                        child: _FirstFloorCard(
                          post: detail.firstFloor,
                          threadId: widget.threadId,
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _DetailSortBar(
                          currentSort: _currentSort,
                          onChanged: _changeSort,
                        ),
                      ),

                      // ── Page Indicator ─────────────────────────────
                      SliverToBoxAdapter(
                        child: _PageIndicator(
                          currentPage: detail.currentPage,
                          totalPage: detail.totalPage,
                          isLoading: provider.isLoadingDetail,
                          onPageChanged: _loadPage,
                        ),
                      ),

                      // ── Posts ───────────────────────────────────────
                      if (detail.posts.isEmpty)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                '暂无回复',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final post = detail.posts[index];
                            return _PostCard(
                              post: post,
                              threadId: widget.threadId,
                              index: index + 1,
                              onReload: _refresh,
                              onReplyToSubPost: _startReplyToPost,
                            );
                          }, childCount: detail.posts.length),
                        ),

                      // ── Load More / Page Nav ───────────────────────
                      if (detail.hasMore)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: FilledButton.tonal(
                                onPressed: provider.isLoadingDetail
                                    ? null
                                    : () => _loadPage(detail.currentPage + 1),
                                child: provider.isLoadingDetail
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('加载下一页'),
                              ),
                            ),
                          ),
                        ),

                      // Bottom padding so content isn't hidden behind reply bar
                      const SliverPadding(padding: EdgeInsets.only(bottom: 12)),
                    ],
                  ),
                );
              },
            ),
          ),

          // ── Reply Input Bar ────────────────────────────────────────
          _ReplyBar(
            controller: _replyController,
            focusNode: _replyFocusNode,
            isSending: _isSending,
            onSend: _sendReply,
            colorScheme: colorScheme,
            replyTargetLabel: _replyTargetPost == null
                ? null
                : _replyTargetLabel(),
            onClearReplyTarget: _clearReplyTarget,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// First Floor Card
// ═══════════════════════════════════════════════════════════════════════════════

class _FirstFloorCard extends StatelessWidget {
  const _FirstFloorCard({required this.post, required this.threadId});

  final Post post;
  final int threadId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (post.content.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.primaryContainer.withOpacity(0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.article_outlined,
                size: 16,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '楼主',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              _LikeButton(post: post, threadId: threadId, objType: 3),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            post.content,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Post Card
// ═══════════════════════════════════════════════════════════════════════════════

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.threadId,
    required this.index,
    required this.onReload,
    required this.onReplyToSubPost,
  });

  final Post post;
  final int threadId;
  final int index;
  final Future<void> Function() onReload;
  final ValueChanged<Post> onReplyToSubPost;

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurfaceVariant.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  '删除回复',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      title: const Text('确认删除'),
                      content: const Text('确定要删除这条回复吗？此操作不可撤销。'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogCtx, false),
                          child: const Text('取消'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogCtx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                          ),
                          child: const Text('删除'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    await context.read<ThreadProvider>().deletePost(post.id);
                    if (context.mounted) {
                      await onReload();
                    }
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onLongPress: () => _showContextMenu(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Row ─────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$index楼',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _LikeButton(post: post, threadId: threadId, objType: 1),
                ],
              ),
              const SizedBox(height: 8),

              // ── Content ────────────────────────────────────────────
              SelectableText(
                post.content,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),

              // ── Sub-posts ──────────────────────────────────────────
              if (post.subPosts.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withOpacity(
                      0.35,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '楼中楼',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _showNestedFloorSheet(context),
                            child: const Text('查看全部'),
                          ),
                        ],
                      ),
                      for (int i = 0; i < post.subPosts.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 16,
                            color: colorScheme.outlineVariant.withOpacity(0.3),
                          ),
                        _SubPostItem(
                          subPost: post.subPosts[i],
                          onReply: () => onReplyToSubPost(post.subPosts[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showNestedFloorSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NestedFloorSheet(
        post: post,
        threadId: threadId,
        onReplyToPost: onReplyToSubPost,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Sub-Post Item
// ═══════════════════════════════════════════════════════════════════════════════

class _SubPostItem extends StatelessWidget {
  const _SubPostItem({required this.subPost, this.onReply});

  final Post subPost;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.subdirectory_arrow_right_rounded,
              size: 14,
              color: colorScheme.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                subPost.content,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
            if (subPost.agreeNum > 0) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.thumb_up_outlined,
                size: 12,
                color: colorScheme.onSurfaceVariant.withOpacity(0.5),
              ),
              const SizedBox(width: 2),
              Text(
                '${subPost.agreeNum}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                ),
              ),
            ],
          ],
        ),
        if (onReply != null)
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 4),
            child: TextButton(
              onPressed: onReply,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('回复'),
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Like Button
// ═══════════════════════════════════════════════════════════════════════════════

class _LikeButton extends StatelessWidget {
  const _LikeButton({
    required this.post,
    required this.threadId,
    required this.objType,
  });

  final Post post;
  final int threadId;
  final int objType; // 3 = thread first floor, 1 = post

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        final provider = context.read<ThreadProvider>();
        await provider.toggleLike(
          threadId,
          objType,
          post.hasAgree ? 1 : 0,
          postId: objType == 3 ? null : post.id,
        );

        if (context.mounted && provider.detailError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(provider.detailError!),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              post.hasAgree ? Icons.thumb_up : Icons.thumb_up_outlined,
              size: 16,
              color: post.hasAgree
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            if (post.agreeNum > 0) ...[
              const SizedBox(width: 4),
              Text(
                '${post.agreeNum}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: post.hasAgree
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Page Indicator & Navigation
// ═══════════════════════════════════════════════════════════════════════════════

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({
    required this.currentPage,
    required this.totalPage,
    required this.isLoading,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPage;
  final bool isLoading;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (totalPage <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Previous page
          IconButton.filledTonal(
            onPressed: currentPage > 1 && !isLoading
                ? () => onPageChanged(currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
            iconSize: 20,
            visualDensity: VisualDensity.compact,
          ),

          const SizedBox(width: 12),

          // Page number
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$currentPage / $totalPage',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w500,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Next page
          IconButton.filledTonal(
            onPressed: currentPage < totalPage && !isLoading
                ? () => onPageChanged(currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
            iconSize: 20,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _DetailSortBar extends StatelessWidget {
  const _DetailSortBar({required this.currentSort, required this.onChanged});

  final int currentSort;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: SegmentedButton<int>(
        segments: const [
          ButtonSegment<int>(value: 0, label: Text('正序')),
          ButtonSegment<int>(value: 1, label: Text('倒序')),
          ButtonSegment<int>(value: 2, label: Text('热门')),
        ],
        selected: {currentSort},
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}

class _NestedFloorSheet extends StatelessWidget {
  const _NestedFloorSheet({
    required this.post,
    required this.threadId,
    required this.onReplyToPost,
  });

  final Post post;
  final int threadId;
  final ValueChanged<Post> onReplyToPost;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: FutureBuilder<List<Post>>(
          future: context.read<ThreadProvider>().loadNestedFloor(
            postId: post.id,
            threadId: threadId,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final message = snapshot.error is TiebaApiException
                  ? (snapshot.error as TiebaApiException).message
                  : snapshot.error.toString();
              return _DetailErrorView(
                message: message,
                onRetry: () => Navigator.of(context).pop(),
              );
            }

            final nestedPosts = snapshot.data ?? const <Post>[];
            if (nestedPosts.isEmpty) {
              return const Center(child: Text('暂无楼中楼内容'));
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Text(
                    '楼层详情',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: nestedPosts.length,
                    separatorBuilder: (_, index) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final nestedPost = nestedPosts[index];
                      return _SubPostItem(
                        subPost: nestedPost,
                        onReply: () {
                          Navigator.of(context).pop();
                          onReplyToPost(nestedPost);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Reply Input Bar
// ═══════════════════════════════════════════════════════════════════════════════

class _ReplyBar extends StatelessWidget {
  const _ReplyBar({
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.onSend,
    required this.colorScheme,
    this.replyTargetLabel,
    this.onClearReplyTarget,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final VoidCallback onSend;
  final ColorScheme colorScheme;
  final String? replyTargetLabel;
  final VoidCallback? onClearReplyTarget;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.4)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (replyTargetLabel != null) ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.reply_rounded,
                            size: 14,
                            color: colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            replyTargetLabel!,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: colorScheme.onSecondaryContainer,
                                ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: onClearReplyTarget,
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: replyTargetLabel == null ? '写回复…' : '回复楼中楼…',
                        hintStyle: TextStyle(
                          color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withOpacity(0.4),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        isDense: true,
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: isSending ? null : onSend,
                    icon: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      disabledBackgroundColor: colorScheme.primary.withOpacity(
                        0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Detail Error View
// ═══════════════════════════════════════════════════════════════════════════════

class _DetailErrorView extends StatelessWidget {
  const _DetailErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: colorScheme.error.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              '加载失败',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.tonal(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
