String? validateTiebaContent(String content) {
  if (content.length > 1000) {
    return '内容不能超过1000个字符';
  }

  final markdownPatterns = <RegExp>[
    RegExp(r'https?://', caseSensitive: false),
    RegExp(r'\[[^\]]+\]\([^\)]+\)'),
    RegExp(r'(^|\n)#{1,6}\s', multiLine: true),
    RegExp(r'(^|\n)\s*[-*+]\s', multiLine: true),
    RegExp(r'(^|\n)\s*\d+\.\s', multiLine: true),
    RegExp(r'`[^`]+`'),
    RegExp(r'\*\*[^*]+\*\*'),
    RegExp(r'__[^_]+__'),
  ];

  for (final pattern in markdownPatterns) {
    if (pattern.hasMatch(content)) {
      return '内容仅支持纯文本，请移除链接或 Markdown 格式';
    }
  }

  return null;
}
