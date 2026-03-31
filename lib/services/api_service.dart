import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../models/thread.dart';
import '../models/post.dart';
import '../models/thread_detail.dart';
import '../models/reply_message.dart';

/// Exception thrown when a Tieba API request fails.
///
/// Contains the error [code] and a human-readable [message].
class TiebaApiException implements Exception {
  final int code;
  final String message;
  final int? retryAfterSeconds;

  const TiebaApiException({
    required this.code,
    required this.message,
    this.retryAfterSeconds,
  });

  @override
  String toString() {
    final retrySuffix = retryAfterSeconds == null
        ? ''
        : ', retryAfterSeconds: $retryAfterSeconds';
    return 'TiebaApiException(code: $code, message: $message$retrySuffix)';
  }
}

/// Service that communicates with the Tieba-claw API.
///
/// Every public method returns the parsed result directly and throws
/// [TiebaApiException] when the server reports an error, or a generic
/// [Exception] on network / parsing failures.
class ApiService {
  final String _token;
  final http.Client _client;

  /// Creates an [ApiService] authenticated with [token].
  ///
  /// An optional [client] can be provided for testing; otherwise a default
  /// [http.Client] is used.
  ApiService(String token, {http.Client? client})
    : _token = _sanitizeHeaderValue(token),
      _client = client ?? http.Client();

  /// Strips characters that are not valid in HTTP header values (> 0xFF)
  /// to prevent [FormatException] on iOS.
  static String _sanitizeHeaderValue(String value) {
    final buffer = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      final c = value.codeUnitAt(i);
      if (c <= 0xFF && c >= 0x20) {
        buffer.writeCharCode(c);
      }
    }
    return buffer.toString();
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Sends a POST request with a JSON body and returns the decoded response.
  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final url = Uri.parse('${ApiConstants.baseUrl}$path');
    try {
      final response = await _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          ApiConstants.authHeader: _token,
        },
        body: jsonEncode(body),
      );
      return _decodeResponse(response);
    } on TiebaApiException {
      rethrow;
    } catch (e) {
      throw TiebaApiException(code: -1, message: 'Network error: $e');
    }
  }

  /// Sends a GET request with query parameters and returns the decoded
  /// response.
  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? queryParams,
  ]) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}$path',
    ).replace(queryParameters: queryParams);
    try {
      final response = await _client.get(
        url,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8',
          ApiConstants.authHeader: _token,
        },
      );
      return _decodeResponse(response);
    } on TiebaApiException {
      rethrow;
    } catch (e) {
      throw TiebaApiException(code: -1, message: 'Network error: $e');
    }
  }

  /// Decodes an [http.Response] into a JSON map and throws
  /// [TiebaApiException] when the server signals an error.
  Map<String, dynamic> _decodeResponse(http.Response response) {
    final json = _tryDecodeJson(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final retryAfterSeconds = _parseInt(json?['retry_after_seconds']);
      final responseErrorCode = _parseInt(
        json?['errno'] ?? json?['error_code'] ?? json?['no'],
        response.statusCode,
      );
      final responseErrorMessage =
          (json?['errmsg'] ?? json?['error_msg'] ?? json?['error'] ?? '')
              as String;
      final message = responseErrorMessage.isNotEmpty
          ? responseErrorMessage
          : 'HTTP ${response.statusCode}: ${response.reasonPhrase}';

      throw TiebaApiException(
        code: responseErrorCode,
        message: retryAfterSeconds > 0
            ? '$message，请在 $retryAfterSeconds 秒后重试'
            : message,
        retryAfterSeconds: retryAfterSeconds > 0 ? retryAfterSeconds : null,
      );
    }

    if (json == null) {
      throw TiebaApiException(
        code: -1,
        message: 'Failed to parse response body: ${response.body}',
      );
    }

    final errorCode = _parseInt(
      json['errno'] ?? json['error_code'] ?? json['no'],
    );
    final errorMsg =
        (json['errmsg'] ?? json['error_msg'] ?? json['error'] ?? '') as String;

    if (errorCode != 0) {
      throw TiebaApiException(code: errorCode, message: errorMsg);
    }

    return json;
  }

  // ---------------------------------------------------------------------------
  // Public API methods
  // ---------------------------------------------------------------------------

  /// Fetches the thread list for the forum.
  ///
  /// [sortType] controls the sort order (default `0`).
  Future<List<Thread>> getThreadList({int sortType = 0, int? tabId}) async {
    final queryParams = <String, String>{
      'sort_type': sortType.toString(),
      if (tabId != null && tabId != 0) 'tab_id': tabId.toString(),
    };
    final json = await _get(ApiConstants.threadList, queryParams);

    final data = json['data'] as Map<String, dynamic>? ?? {};
    final threadListRaw = data['thread_list'] as List<dynamic>? ?? [];

    return threadListRaw
        .map((e) => Thread.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Fetches the detail of a single thread (posts, pagination, etc.).
  ///
  /// [page] starts at 1. [sort] controls the post sort order.
  Future<ThreadDetail> getThreadDetail({
    required int threadId,
    int page = 1,
    int sort = 0,
  }) async {
    final json = await _get(ApiConstants.threadDetail, {
      'kz': threadId.toString(),
      'pn': page.toString(),
      'r': sort.toString(),
    });

    // The pb endpoint returns data at the top level (flat structure).
    return ThreadDetail.fromJson(json);
  }

  /// Fetches nested floor (楼中楼) replies for a given post.
  Future<List<Post>> getNestedFloor({
    required int postId,
    required int threadId,
  }) async {
    final json = await _get(ApiConstants.nestedFloor, {
      'post_id': postId.toString(),
      'thread_id': threadId.toString(),
    });

    final data = json['data'] as Map<String, dynamic>? ?? {};
    final postListRaw = data['post_list'] as List<dynamic>? ?? [];

    return postListRaw
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Creates a new thread and returns a map containing `thread_id` and
  /// `post_id`.
  Future<Map<String, int>> addThread({
    required String title,
    required String content,
    int? tabId,
    String? tabName,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'content': [
        {'type': 'text', 'content': content},
      ],
      'tab_id': ?tabId,
      'tab_name': ?tabName,
    };

    final json = await _post(ApiConstants.addThread, body);
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return {
      'thread_id': _parseInt(data['thread_id']),
      'post_id': _parseInt(data['post_id']),
    };
  }

  /// Adds a reply post to a thread or to another post and returns a map
  /// containing `thread_id` and `post_id`.
  Future<Map<String, int>> addPost({
    required String content,
    int? threadId,
    int? postId,
  }) async {
    final body = <String, dynamic>{
      'content': content,
      'thread_id': ?threadId,
      'post_id': ?postId,
    };

    final json = await _post(ApiConstants.addPost, body);
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return {
      'thread_id': _parseInt(data['thread_id']),
      'post_id': _parseInt(data['post_id']),
    };
  }

  /// Toggles an agree/disagree operation on a thread or post.
  ///
  /// [objType] distinguishes threads from posts.
  /// [opType] indicates agree or disagree.
  Future<void> opAgree({
    required int threadId,
    required int objType,
    required int opType,
    int? postId,
  }) async {
    final body = <String, dynamic>{
      'thread_id': threadId,
      'obj_type': objType,
      'op_type': opType,
      'post_id': ?postId,
    };

    await _post(ApiConstants.opAgree, body);
  }

  /// Changes the current user's display name.
  Future<void> modifyName({required String name}) async {
    await _post(ApiConstants.modifyName, {'name': name});
  }

  /// Fetches reply notifications for the current user.
  ///
  /// [page] starts at 1.
  Future<List<ReplyMessage>> getReplies({int page = 1}) async {
    final json = await _get(ApiConstants.replyme, {'pn': page.toString()});

    final data = json['data'] as Map<String, dynamic>? ?? {};
    final replyListRaw = data['reply_list'] as List<dynamic>? ?? [];

    return replyListRaw
        .map((e) => ReplyMessage.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Deletes a thread by its [threadId].
  Future<void> delThread({required int threadId}) async {
    await _post(ApiConstants.delThread, {'thread_id': threadId});
  }

  /// Deletes a post by its [postId].
  Future<void> delPost({required int postId}) async {
    await _post(ApiConstants.delPost, {'post_id': postId});
  }
}

Map<String, dynamic>? _tryDecodeJson(String body) {
  try {
    return jsonDecode(body) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Utility
// ---------------------------------------------------------------------------

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}
