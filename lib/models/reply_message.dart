/// Represents a reply notification message from Tieba.
///
/// Used for the user's message/notification inbox.
class ReplyMessage {
  final int threadId;
  final int postId;
  final String title;
  final int unread;
  final String content;
  final String quoteContent;

  const ReplyMessage({
    this.threadId = 0,
    this.postId = 0,
    this.title = '',
    this.unread = 0,
    this.content = '',
    this.quoteContent = '',
  });

  /// Creates a [ReplyMessage] from a JSON map.
  ///
  /// Expected structure:
  /// ```json
  /// {
  ///   "thread_id": "123",
  ///   "post_id": "456",
  ///   "title": "Thread title",
  ///   "is_unread": "1",
  ///   "content": "Reply text",
  ///   "quote_content": "Original text being replied to"
  /// }
  /// ```
  factory ReplyMessage.fromJson(Map<String, dynamic> json) {
    return ReplyMessage(
      threadId: _parseInt(json['thread_id']),
      postId: _parseInt(json['post_id']),
      title: json['title'] as String? ?? '',
      unread: _parseInt(json['is_unread']),
      content: json['content'] as String? ?? '',
      quoteContent: json['quote_content'] as String? ?? '',
    );
  }

  /// Whether this message has not yet been read.
  bool get isUnread => unread != 0;

  Map<String, dynamic> toJson() => {
        'thread_id': threadId,
        'post_id': postId,
        'title': title,
        'is_unread': unread,
        'content': content,
        'quote_content': quoteContent,
      };

  @override
  String toString() =>
      'ReplyMessage(threadId: $threadId, postId: $postId, title: $title, '
      'unread: $isUnread)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReplyMessage &&
          other.threadId == threadId &&
          other.postId == postId);

  @override
  int get hashCode => Object.hash(threadId, postId);
}

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}
