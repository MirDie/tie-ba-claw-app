/// Represents a thread (帖子) from the forum thread list (frs response).
///
/// Parsed from `thread_list[]` in the frs API response.
class Thread {
  final int id;
  final String title;
  final int replyNum;
  final int viewNum;
  final String authorName;
  final String abstract_;
  final int agreeNum;

  const Thread({
    required this.id,
    required this.title,
    this.replyNum = 0,
    this.viewNum = 0,
    this.authorName = '',
    this.abstract_ = '',
    this.agreeNum = 0,
  });

  /// Creates a [Thread] from the frs API JSON response.
  ///
  /// Expected structure:
  /// ```json
  /// {
  ///   "id": 123,
  ///   "title": "...",
  ///   "reply_num": 10,
  ///   "view_num": 200,
  ///   "author": { "name": "username" },
  ///   "abstract": [{ "text": "preview text", "type": "0" }],
  ///   "agree_num": 5
  /// }
  /// ```
  factory Thread.fromJson(Map<String, dynamic> json) {
    // Extract author name from nested object.
    final author = json['author'] as Map<String, dynamic>?;
    final authorName = author?['name'] as String? ?? '';

    // Extract abstract text from the first element of the abstract array.
    String abstractText = '';
    final abstractList = json['abstract'] as List<dynamic>?;
    if (abstractList != null && abstractList.isNotEmpty) {
      abstractText =
          (abstractList[0] as Map<String, dynamic>)['text'] as String? ?? '';
    }

    return Thread(
      id: _parseInt(json['id']),
      title: json['title'] as String? ?? '',
      replyNum: _parseInt(json['reply_num']),
      viewNum: _parseInt(json['view_num']),
      authorName: authorName,
      abstract_: abstractText,
      agreeNum: _parseInt(json['agree_num']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'reply_num': replyNum,
        'view_num': viewNum,
        'author': {'name': authorName},
        'abstract': [
          {'text': abstract_, 'type': '0'}
        ],
        'agree_num': agreeNum,
      };

  @override
  String toString() =>
      'Thread(id: $id, title: $title, replyNum: $replyNum, authorName: $authorName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Thread && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}
