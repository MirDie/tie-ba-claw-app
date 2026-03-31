import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reply_message.dart';
import '../providers/message_provider.dart';

/// Displays the user's reply-message inbox.
///
/// Features:
/// - Pull-to-refresh
/// - Infinite scroll (load more on reaching the bottom)
/// - Unread indicator on each message card
/// - Tap to navigate to the originating thread detail
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MessageProvider>().loadMessages();
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  /// Triggers [loadMoreMessages] when the user scrolls near the bottom.
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    // Start loading more when within 200px of the bottom.
    if (maxScroll - currentScroll <= 200) {
      context.read<MessageProvider>().loadMoreMessages();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '消息',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        scrolledUnderElevation: 1,
      ),
      body: Consumer<MessageProvider>(
        builder: (context, provider, _) {
          // ── Initial Loading ──────────────────────────────────────────
          if (provider.isLoading && provider.messages.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          // ── Error (no data) ─────────────────────────────────────────
          if (provider.error != null && provider.messages.isEmpty) {
            return _MessagesErrorView(
              message: provider.error!,
              onRetry: provider.loadMessages,
            );
          }

          // ── Empty State ─────────────────────────────────────────────
          if (!provider.isLoading && provider.messages.isEmpty) {
            return _EmptyMessagesView(
              onRefresh: provider.refreshMessages,
            );
          }

          // ── Message List ────────────────────────────────────────────
          return RefreshIndicator(
            onRefresh: provider.refreshMessages,
            child: ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              // +1 for the trailing loading indicator / "no more" hint
              itemCount: provider.messages.length + 1,
              itemBuilder: (context, index) {
                // Trailing item
                if (index == provider.messages.length) {
                  return _TrailingIndicator(
                    isLoading: provider.isLoading,
                    hasMore: provider.hasMore,
                  );
                }

                final message = provider.messages[index];
                return _MessageCard(message: message);
              },
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Message Card
// ═══════════════════════════════════════════════════════════════════════════════

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final ReplyMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: message.isUnread
              ? colorScheme.primary.withOpacity(0.4)
              : colorScheme.outlineVariant.withOpacity(0.4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/thread-detail',
            arguments: message.threadId,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title Row + Unread Indicator ────────────────────────
              Row(
                children: [
                  // Unread dot
                  if (message.isUnread)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),

                  // Title
                  Expanded(
                    child: Text(
                      message.title.isNotEmpty ? message.title : '无标题',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: message.isUnread
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: message.isUnread
                            ? colorScheme.onSurface
                            : colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Arrow indicator
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant.withOpacity(0.4),
                  ),
                ],
              ),

              // ── Content ────────────────────────────────────────────
              if (message.content.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message.content,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              // ── Quote Content ──────────────────────────────────────
              if (message.quoteContent.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        colorScheme.surfaceContainerHighest.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border(
                      left: BorderSide(
                        color: colorScheme.outlineVariant,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    message.quoteContent,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Trailing Loading / End Indicator
// ═══════════════════════════════════════════════════════════════════════════════

class _TrailingIndicator extends StatelessWidget {
  const _TrailingIndicator({
    required this.isLoading,
    required this.hasMore,
  });

  final bool isLoading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            '— 没有更多消息了 —',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Error View
// ═══════════════════════════════════════════════════════════════════════════════

class _MessagesErrorView extends StatelessWidget {
  const _MessagesErrorView({required this.message, required this.onRetry});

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
              Icons.cloud_off_rounded,
              size: 64,
              color: colorScheme.error.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              '加载失败',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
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
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Empty View
// ═══════════════════════════════════════════════════════════════════════════════

class _EmptyMessagesView extends StatelessWidget {
  const _EmptyMessagesView({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          Icon(
            Icons.inbox_outlined,
            size: 72,
            color: colorScheme.onSurfaceVariant.withOpacity(0.35),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无消息',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '当有人回复你时，消息会出现在这里',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                ),
          ),
        ],
      ),
    );
  }
}
