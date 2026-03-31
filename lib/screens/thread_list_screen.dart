import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/thread.dart' as models;
import '../providers/thread_provider.dart';

/// The main screen that displays the forum thread list.
///
/// Features:
/// - Sort toggle between "最新" (newest, type 0) and "热门" (hot, type 3)
/// - Pull-to-refresh
/// - Navigation to thread detail, messages, settings, and create-thread
class ThreadListScreen extends StatefulWidget {
  const ThreadListScreen({super.key});

  @override
  State<ThreadListScreen> createState() => _ThreadListScreenState();
}

class _ThreadListScreenState extends State<ThreadListScreen> {
  @override
  void initState() {
    super.initState();
    // Load threads on first build, after the widget tree is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ThreadProvider>().loadThreads();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '贴吧',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        scrolledUnderElevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.mail_outline_rounded),
            tooltip: '消息',
            onPressed: () => Navigator.pushNamed(context, '/messages'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/create-thread'),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('发帖'),
      ),
      body: Column(
        children: [
          // ── Sort Toggle ──────────────────────────────────────────────
          _SortToggle(
            colorScheme: colorScheme,
          ),
          const Divider(height: 1),

          // ── Thread List ──────────────────────────────────────────────
          Expanded(
            child: Consumer<ThreadProvider>(
              builder: (context, provider, _) {
                // Loading state
                if (provider.isLoading && provider.threads.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Error state
                if (provider.error != null && provider.threads.isEmpty) {
                  return _ErrorView(
                    message: provider.error!,
                    onRetry: provider.loadThreads,
                  );
                }

                // Empty state
                if (!provider.isLoading && provider.threads.isEmpty) {
                  return _EmptyView(onRefresh: provider.refreshThreads);
                }

                // Thread list
                return RefreshIndicator(
                  onRefresh: provider.refreshThreads,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: provider.threads.length,
                    itemBuilder: (context, index) {
                      final thread = provider.threads[index];
                      return _ThreadCard(thread: thread);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Sort Toggle
// ═══════════════════════════════════════════════════════════════════════════════

class _SortToggle extends StatelessWidget {
  const _SortToggle({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Consumer<ThreadProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SegmentedButton<int>(
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            segments: const [
              ButtonSegment<int>(
                value: 0,
                label: Text('最新'),
                icon: Icon(Icons.access_time_rounded),
              ),
              ButtonSegment<int>(
                value: 3,
                label: Text('热门'),
                icon: Icon(Icons.local_fire_department_rounded),
              ),
            ],
            selected: {provider.sortType},
            onSelectionChanged: (selection) {
              provider.setSortType(selection.first);
            },
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Thread Card
// ═══════════════════════════════════════════════════════════════════════════════

class _ThreadCard extends StatelessWidget {
  const _ThreadCard({required this.thread});

  final models.Thread thread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/thread-detail',
            arguments: thread.id,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                thread.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              // Abstract
              if (thread.abstract_.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  thread.abstract_,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 10),

              // Bottom row: author + stats
              Row(
                children: [
                  // Author chip
                  Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    thread.authorName,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),

                  const Spacer(),

                  // Reply count
                  _StatChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    value: _formatCount(thread.replyNum),
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),

                  // View count
                  _StatChip(
                    icon: Icons.visibility_outlined,
                    value: _formatCount(thread.viewNum),
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),

                  // Like count
                  _StatChip(
                    icon: Icons.thumb_up_outlined,
                    value: _formatCount(thread.agreeNum),
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatCount(int count) {
    if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Stat Chip (icon + number)
// ═══════════════════════════════════════════════════════════════════════════════

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
              ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Error View
// ═══════════════════════════════════════════════════════════════════════════════

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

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

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Icon(
            Icons.forum_outlined,
            size: 72,
            color: colorScheme.onSurfaceVariant.withOpacity(0.4),
          ),
          const SizedBox(height: 16),
          Text(
            '还没有帖子',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '下拉刷新或点击右下角按钮发布新帖',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
          ),
        ],
      ),
    );
  }
}
