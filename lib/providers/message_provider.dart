import 'package:flutter/foundation.dart';

import '../models/reply_message.dart';
import '../services/api_service.dart';

/// Provider that manages the user's reply-message inbox.
///
/// Supports initial loading, pull-to-refresh, and incremental
/// "load more" pagination. Requires an [ApiService] instance to be
/// injected via [setApiService] before any API calls are made.
class MessageProvider extends ChangeNotifier {
  ApiService? _apiService;

  List<ReplyMessage> _messages = [];
  bool _isLoading = false;
  String? _error;
  int _currentPage = 1;
  bool _hasMore = true;

  /// The current list of reply messages.
  List<ReplyMessage> get messages => _messages;

  /// Whether a message-list request is currently in progress.
  bool get isLoading => _isLoading;

  /// The last error message, or `null` if the most recent request succeeded.
  String? get error => _error;

  /// The page number that was most recently loaded.
  int get currentPage => _currentPage;

  /// Whether there are potentially more pages to load.
  bool get hasMore => _hasMore;

  /// Sets the [ApiService] used by this provider.
  ///
  /// Must be called before invoking any API methods (e.g. after login).
  void setApiService(ApiService service) {
    _apiService = service;
  }

  /// Loads reply messages for the given [page].
  ///
  /// When [page] is 1 the existing list is replaced; otherwise the new
  /// messages are appended (used by [loadMoreMessages]).
  Future<void> loadMessages({int page = 1}) async {
    if (_apiService == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _apiService!.getReplies(page: page);

      if (page == 1) {
        _messages = result;
      } else {
        _messages = [..._messages, ...result];
      }

      _currentPage = page;

      // If the API returned an empty list we assume there are no more pages.
      _hasMore = result.isNotEmpty;
      _error = null;
    } on TiebaApiException catch (e) {
      _error = e.toString();
    } catch (e) {
      _error = 'Failed to load messages: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Convenience method that resets to page 1 and reloads.
  ///
  /// Useful for pull-to-refresh gestures.
  Future<void> refreshMessages() async {
    _currentPage = 1;
    _hasMore = true;
    _messages = [];
    notifyListeners();
    await loadMessages(page: 1);
  }

  /// Loads the next page of messages and appends them to the current list.
  ///
  /// Does nothing if a request is already in progress or there are no more
  /// pages to load.
  Future<void> loadMoreMessages() async {
    if (_isLoading || !_hasMore) return;
    await loadMessages(page: _currentPage + 1);
  }
}
