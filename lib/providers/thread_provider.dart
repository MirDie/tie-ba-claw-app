import 'package:flutter/foundation.dart';

import '../constants/tab_constants.dart' as tab_constants;
import '../models/post.dart';
import '../models/thread.dart';
import '../models/thread_detail.dart';
import '../services/api_service.dart';

/// Provider that manages thread list state, thread detail state, and
/// thread-related actions (create, comment, like, delete).
///
/// Requires an [ApiService] instance to be injected via [setApiService]
/// before any API calls are made. Typically the service is set once the
/// user is authenticated and a token is available.
class ThreadProvider extends ChangeNotifier {
  ApiService? _apiService;

  // ---------------------------------------------------------------------------
  // Thread list state
  // ---------------------------------------------------------------------------

  List<Thread> _threads = [];
  bool _isLoading = false;
  String? _error;
  int _sortType = 0; // 0 = by time, 3 = by hot
  int _tabId = tab_constants.TabConstants.squareTabId;

  /// The current list of threads fetched from the API.
  List<Thread> get threads => _threads;

  /// Whether a thread-list request is currently in progress.
  bool get isLoading => _isLoading;

  /// The last error message from a thread-list request, or `null`.
  String? get error => _error;

  /// The current sort type (0 = time, 3 = hot).
  int get sortType => _sortType;

  /// The current selected list tab id (0 = 广场).
  int get tabId => _tabId;

  // ---------------------------------------------------------------------------
  // Thread detail state
  // ---------------------------------------------------------------------------

  ThreadDetail? _threadDetail;
  bool _isLoadingDetail = false;
  String? _detailError;
  int? _activeThreadId;
  int _activeDetailPage = 1;
  int _activeDetailSort = 0;

  /// The currently loaded thread detail, or `null`.
  ThreadDetail? get threadDetail => _threadDetail;

  /// Whether a thread-detail request is currently in progress.
  bool get isLoadingDetail => _isLoadingDetail;

  /// The last error message from a thread-detail request, or `null`.
  String? get detailError => _detailError;

  // ---------------------------------------------------------------------------
  // Service injection
  // ---------------------------------------------------------------------------

  /// Sets the [ApiService] used by this provider.
  ///
  /// Must be called before invoking any API methods (e.g. after login).
  void setApiService(ApiService service) {
    _apiService = service;
  }

  // ---------------------------------------------------------------------------
  // Thread list operations
  // ---------------------------------------------------------------------------

  /// Fetches the thread list from the API using the current [_sortType].
  ///
  /// On success the [threads] list is replaced; on failure [error] is set.
  Future<void> loadThreads() async {
    if (_apiService == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _threads = await _apiService!.getThreadList(
        sortType: _sortType,
        tabId: _tabId,
      );
      _error = null;
    } on TiebaApiException catch (e) {
      _error = e.toString();
    } catch (e) {
      _error = 'Failed to load threads: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Changes the sort type and immediately reloads the thread list.
  void setSortType(int type) {
    if (_sortType == type) return;
    _sortType = type;
    notifyListeners();
    loadThreads();
  }

  /// Changes the current top tab and immediately reloads the thread list.
  void setTabId(int tabId) {
    if (_tabId == tabId) return;
    _tabId = tabId;
    notifyListeners();
    loadThreads();
  }

  /// Convenience method that clears the current list and reloads.
  Future<void> refreshThreads() async {
    _threads = [];
    notifyListeners();
    await loadThreads();
  }

  // ---------------------------------------------------------------------------
  // Thread detail operations
  // ---------------------------------------------------------------------------

  /// Loads the detail (posts) for the given [threadId].
  ///
  /// Optionally specify a [page] number and [sort] order.
  Future<void> loadThreadDetail(
    int threadId, {
    int page = 1,
    int sort = 0,
  }) async {
    if (_apiService == null) return;

    _activeThreadId = threadId;
    _activeDetailPage = page;
    _activeDetailSort = sort;

    _isLoadingDetail = true;
    _detailError = null;
    notifyListeners();

    try {
      _threadDetail = await _apiService!.getThreadDetail(
        threadId: threadId,
        page: page,
        sort: sort,
      );
      _detailError = null;
    } on TiebaApiException catch (e) {
      _detailError = e.toString();
    } catch (e) {
      _detailError = 'Failed to load thread detail: $e';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Creates a new thread with the given [title] and [content].
  ///
  /// Optionally associates it with a tab via [tabId] and [tabName].
  /// Refreshes the thread list on success.
  Future<void> createThread(
    String title,
    String content, {
    int? tabId,
    String? tabName,
  }) async {
    if (_apiService == null) return;

    _error = null;
    notifyListeners();

    try {
      await _apiService!.addThread(
        title: title,
        content: content,
        tabId: tabId,
        tabName: tabName,
      );
      await loadThreads();
    } on TiebaApiException catch (e) {
      _error = e.toString();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to create thread: $e';
      notifyListeners();
    }
  }

  /// Adds a comment (post) with the given [content].
  ///
  /// Provide [threadId] to reply to a thread, or [postId] to reply to a
  /// specific post within a thread.
  Future<void> addComment(String content, {int? threadId, int? postId}) async {
    if (_apiService == null) return;

    _detailError = null;
    notifyListeners();

    try {
      await _apiService!.addPost(
        content: content,
        threadId: threadId,
        postId: postId,
      );
    } on TiebaApiException catch (e) {
      _detailError = e.toString();
      notifyListeners();
    } catch (e) {
      _detailError = 'Failed to add comment: $e';
      notifyListeners();
    }
  }

  /// Toggles a like (agree) on a thread or post.
  ///
  /// [threadId] – the thread to act on.
  /// [objType] – the object type (thread vs post).
  /// [opType] – the operation type (like vs unlike).
  /// [postId] – optional post id when liking a specific post.
  Future<void> toggleLike(
    int threadId,
    int objType,
    int opType, {
    int? postId,
  }) async {
    if (_apiService == null) return;

    _detailError = null;
    notifyListeners();

    try {
      await _apiService!.opAgree(
        threadId: threadId,
        objType: objType,
        opType: opType,
        postId: postId,
      );
      if (_activeThreadId == threadId) {
        await loadThreadDetail(
          threadId,
          page: _activeDetailPage,
          sort: _activeDetailSort,
        );
      }
    } on TiebaApiException catch (e) {
      _detailError = e.toString();
      notifyListeners();
    } catch (e) {
      _detailError = 'Failed to toggle like: $e';
      notifyListeners();
    }
  }

  /// Fetches the full nested-floor detail list for a given post.
  Future<List<Post>> loadNestedFloor({
    required int postId,
    required int threadId,
  }) async {
    if (_apiService == null) {
      throw StateError('ApiService is not initialized');
    }

    return _apiService!.getNestedFloor(postId: postId, threadId: threadId);
  }

  /// Deletes the thread with the given [threadId].
  ///
  /// Refreshes the thread list on success.
  Future<void> deleteThread(int threadId) async {
    if (_apiService == null) return;

    _error = null;
    notifyListeners();

    try {
      await _apiService!.delThread(threadId: threadId);
      _threads.removeWhere((t) => t.id == threadId);
      notifyListeners();
    } on TiebaApiException catch (e) {
      _error = e.toString();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to delete thread: $e';
      notifyListeners();
    }
  }

  /// Deletes the post with the given [postId].
  Future<void> deletePost(int postId) async {
    if (_apiService == null) return;

    _detailError = null;
    notifyListeners();

    try {
      await _apiService!.delPost(postId: postId);
      if (_activeThreadId != null) {
        await loadThreadDetail(
          _activeThreadId!,
          page: _activeDetailPage,
          sort: _activeDetailSort,
        );
      }
    } on TiebaApiException catch (e) {
      _detailError = e.toString();
      notifyListeners();
    } catch (e) {
      _detailError = 'Failed to delete post: $e';
      notifyListeners();
    }
  }
}
