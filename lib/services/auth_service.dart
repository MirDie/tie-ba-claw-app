import 'package:shared_preferences/shared_preferences.dart';

/// Service responsible for persisting and retrieving the Tieba
/// authentication token using [SharedPreferences].
class AuthService {
  static const String _tokenKey = 'tb_token';

  /// Saves the given [token] to local storage.
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Returns the stored token, or `null` if no token has been saved.
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// Removes the stored token from local storage.
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// Returns `true` if a non-empty token is currently stored.
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
