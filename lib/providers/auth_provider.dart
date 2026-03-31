import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

/// Provider that manages authentication state.
///
/// Wraps [AuthService] to persist and expose the current Tieba token,
/// notifying listeners whenever the authentication state changes.
///
/// Usage:
/// ```dart
/// final authProvider = AuthProvider();
/// await authProvider.init(); // call once at app startup
/// ```
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  String? _token;
  bool _isLoading = true;

  /// The current authentication token, or `null` if the user is not logged in.
  String? get token => _token;

  /// Whether the user is currently authenticated (has a non-empty token).
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  /// Whether the provider is still loading the initial token from storage.
  bool get isLoading => _isLoading;

  /// Initializes the provider by loading any previously stored token from
  /// [SharedPreferences].
  ///
  /// Should be called once during app startup before the UI depends on
  /// [isLoggedIn].
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      _token = await _authService.getToken();
    } catch (e) {
      _token = null;
      debugPrint('AuthProvider.init: failed to load token – $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Logs the user in by saving the given [token] to persistent storage
  /// and updating the in-memory state.
  Future<void> login(String token) async {
    try {
      await _authService.saveToken(token);
      _token = token;
    } catch (e) {
      debugPrint('AuthProvider.login: failed to save token – $e');
    }
    notifyListeners();
  }

  /// Logs the user out by clearing the stored token and resetting state.
  Future<void> logout() async {
    try {
      await _authService.clearToken();
    } catch (e) {
      debugPrint('AuthProvider.logout: failed to clear token – $e');
    }
    _token = null;
    notifyListeners();
  }
}
