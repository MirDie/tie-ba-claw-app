import 'post.dart';

/// Represents the full detail view of a thread (pb response).
///
/// Contains pagination info, the first-floor post, title, and all posts.
class ThreadDetail {
  final int currentPage;
  final int totalPage;
  final bool hasMore;
  final Post firstFloor;
  final String title;
  final List<Post> posts;

  const ThreadDetail({
    this.currentPage = 1,
    this.totalPage = 1,
    this.hasMore = false,
    required this.firstFloor,
    this.title = '',
    this.posts = const [],
  });

  /// Creates a [ThreadDetail] from the pb API JSON response.
  ///
  /// Expected top-level structure:
  /// ```json
  /// {
  ///   "page": {
  ///     "current_page": "1",
  ///     "total_page": "5",
  ///     "has_more": "1"
  ///   },
  ///   "first_floor": { ... },
  ///   "thread": { "title": "..." },
  ///   "post_list": [ { ... }, { ... } ]
  /// }
  /// ```
  factory ThreadDetail.fromJson(Map<String, dynamic> json) {
    // Parse pagination.
    final page = json['page'] as Map<String, dynamic>? ?? {};
    final currentPage = _parseInt(page['current_page'], 1);
    final totalPage = _parseInt(page['total_page'], 1);
    final hasMore = _parseBool(page['has_more']);

    // Parse first floor post.
    final firstFloorJson = json['first_floor'] as Map<String, dynamic>?;
    final firstFloor = firstFloorJson != null
        ? Post.fromJson(firstFloorJson)
        : const Post(id: 0);

    // Parse title – may come from a nested thread object or top-level.
    final thread = json['thread'] as Map<String, dynamic>?;
    final title =
        thread?['title'] as String? ??
        firstFloorJson?['title'] as String? ??
        json['title'] as String? ??
        '';

    // Parse post list.
    final postListRaw = json['post_list'] as List<dynamic>?;
    final posts =
        postListRaw
            ?.map((e) => Post.fromJson(e as Map<String, dynamic>))
            .toList(growable: false) ??
        const [];

    return ThreadDetail(
      currentPage: currentPage,
      totalPage: totalPage,
      hasMore: hasMore,
      firstFloor: firstFloor,
      title: title,
      posts: posts,
    );
  }

  Map<String, dynamic> toJson() => {
    'page': {
      'current_page': currentPage,
      'total_page': totalPage,
      'has_more': hasMore ? 1 : 0,
    },
    'first_floor': firstFloor.toJson(),
    'thread': {'title': title},
    'post_list': posts.map((p) => p.toJson()).toList(growable: false),
  };

  @override
  String toString() =>
      'ThreadDetail(title: $title, page: $currentPage/$totalPage, '
      'hasMore: $hasMore, posts: ${posts.length})';
}

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}

/// Parses a bool from `"1"`, `1`, `true`, or similar truthy values.
bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is int) return value != 0;
  if (value is String) return value == '1' || value.toLowerCase() == 'true';
  return false;
}
