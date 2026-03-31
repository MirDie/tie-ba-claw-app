import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/tab_constants.dart' as tab_constants;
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
        title: const Text('贴吧', style: TextStyle(fontWeight: FontWeight.bold)),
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
          // ── Top Tabs ─────────────────────────────────────────────────
          const _TopTabBar(),
          const Divider(height: 1),

          // ── Sort Toggle ──────────────────────────────────────────────
          _SortToggle(colorScheme: colorScheme),
          const Divider(height: 1),

          // ── Thread List ──────────────────────────────────────────────
          Expanded(
            child: Consumer<ThreadProvider>(
              builder: (context, provider, _) {
                // Loading state
                if (provider.isLoading && provider.threads.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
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

class _TopTabBar extends StatefulWidget {
  const _TopTabBar();

  @override
  State<_TopTabBar> createState() => _TopTabBarState();
}

class _TopTabBarState extends State<_TopTabBar> {
  final ScrollController _scrollController = ScrollController();
  bool _showLeadingFade = false;
  bool _showTrailingFade = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateFadeVisibility);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateFadeVisibility(),
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateFadeVisibility)
      ..dispose();
    super.dispose();
  }

  void _updateFadeVisibility() {
    if (!_scrollController.hasClients || !mounted) return;

    final position = _scrollController.position;
    final showLeadingFade = position.pixels > 0.5;
    final showTrailingFade = position.maxScrollExtent - position.pixels > 0.5;

    if (_showLeadingFade == showLeadingFade &&
        _showTrailingFade == showTrailingFade) {
      return;
    }

    setState(() {
      _showLeadingFade = showLeadingFade;
      _showTrailingFade = showTrailingFade;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final surfaceColor = theme.scaffoldBackgroundColor;

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateFadeVisibility(),
    );

    return Consumer<ThreadProvider>(
      builder: (context, provider, _) {
        return SizedBox(
          height: 52,
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (_) {
                  _updateFadeVisibility();
                  return false;
                },
                child: ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: tab_constants.TabConstants.tabs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final tab = tab_constants.TabConstants.tabs[index];
                    final isSelected = provider.tabId == tab.id;

                    return ChoiceChip(
                      label: Text(tab.name),
                      selected: isSelected,
                      onSelected: (_) => provider.setTabId(tab.id),
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        color: isSelected
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? colorScheme.secondaryContainer
                            : colorScheme.outlineVariant,
                      ),
                      backgroundColor: colorScheme.surface,
                      selectedColor: colorScheme.secondaryContainer,
                      shape: const StadiumBorder(),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                    );
                  },
                ),
              ),
              if (_showLeadingFade)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: SizedBox(
                      width: 30,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  surfaceColor,
                                  surfaceColor.withOpacity(0),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Icon(
                              Icons.chevron_left_rounded,
                              size: 16,
                              color: colorScheme.onSurfaceVariant.withOpacity(
                                0.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_showTrailingFade)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: SizedBox(
                      width: 30,
                      child: Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerRight,
                                end: Alignment.centerLeft,
                                colors: [
                                  surfaceColor,
                                  surfaceColor.withOpacity(0),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 2),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: colorScheme.onSurfaceVariant.withOpacity(
                                0.55,
                              ),
                            ),
                          ),
                        ],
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
          Navigator.pushNamed(context, '/thread-detail', arguments: thread.id);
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
                  fontWeight: FontWeight.w700,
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
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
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
