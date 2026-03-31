/// Represents a post (回复) from the thread detail (pb response).
///
/// Parsed from `post_list[]` in the pb API response.
class Post {
  final int id;
  final String content;
  final int agreeNum;
  final bool hasAgree;
  final List<Post> subPosts;

  const Post({
    required this.id,
    this.content = '',
    this.agreeNum = 0,
    this.hasAgree = false,
    this.subPosts = const [],
  });

  /// Creates a [Post] from the pb API JSON response.
  ///
  /// Expected structure:
  /// ```json
  /// {
  ///   "id": 456,
  ///   "content": [{ "type": "0", "text": "post text" }],
  ///   "agree": { "agree_num": 3 },
  ///   "sub_post_list": {
  ///     "sub_post_list": [ { ... }, { ... } ]
  ///   }
  /// }
  /// ```
  factory Post.fromJson(Map<String, dynamic> json) {
    // Extract text content from content array (type "0" = plain text).
    String textContent = '';
    final contentList = json['content'] as List<dynamic>?;
    if (contentList != null && contentList.isNotEmpty) {
      final textParts = <String>[];
      for (final item in contentList) {
        final part = item as Map<String, dynamic>;
        if (part['type']?.toString() == '0') {
          final text = part['text'] as String? ?? '';
          if (text.isNotEmpty) textParts.add(text);
        }
      }
      textContent = textParts.join();
    }

    // Extract agree count from nested agree object.
    final agree = json['agree'] as Map<String, dynamic>?;
    final agreeNum = _parseInt(agree?['agree_num']);
    final hasAgree = _parseBool(agree?['has_agree']);

    // Parse nested sub-post list.
    final subPostListWrapper = json['sub_post_list'] as Map<String, dynamic>?;
    final subPostListRaw =
        subPostListWrapper?['sub_post_list'] as List<dynamic>?;
    final subPosts =
        subPostListRaw
            ?.map((e) => Post.fromJson(e as Map<String, dynamic>))
            .toList(growable: false) ??
        const [];

    return Post(
      id: _parseInt(json['id']),
      content: textContent,
      agreeNum: agreeNum,
      hasAgree: hasAgree,
      subPosts: subPosts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': [
      {'type': '0', 'text': content},
    ],
    'agree': {'agree_num': agreeNum, 'has_agree': hasAgree ? 1 : 0},
    'sub_post_list': {
      'sub_post_list': subPosts.map((p) => p.toJson()).toList(growable: false),
    },
  };

  @override
  String toString() =>
      'Post(id: $id, content: ${content.length > 40 ? '${content.substring(0, 40)}...' : content}, '
      'agreeNum: $agreeNum, subPosts: ${subPosts.length})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Post && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is int) return value != 0;
  if (value is String) return value == '1' || value.toLowerCase() == 'true';
  return false;
}
