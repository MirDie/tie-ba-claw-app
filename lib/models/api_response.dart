/// A generic wrapper for Tieba API responses.
///
/// Handles both common response formats:
/// - `{ "errno": 0, "errmsg": "success", "data": { ... } }`
/// - `{ "error_code": "0", "error_msg": "success", "data": { ... } }`
///
/// Use [ApiResponse.fromJson] with a `fromJsonT` callback to deserialize
/// the inner `data` field into a typed model:
///
/// ```dart
/// final response = ApiResponse.fromJson(
///   jsonMap,
///   (data) => ThreadDetail.fromJson(data),
/// );
/// ```
class ApiResponse<T> {
  /// The error code. `0` indicates success.
  final int errorCode;

  /// A human-readable error message. Empty on success.
  final String errorMsg;

  /// The deserialized response payload, or `null` if the request failed
  /// or the `data` field was absent.
  final T? data;

  const ApiResponse({
    this.errorCode = 0,
    this.errorMsg = '',
    this.data,
  });

  /// Whether the API call was successful (error code is 0).
  bool get isSuccess => errorCode == 0;

  /// Whether the API call failed.
  bool get isError => !isSuccess;

  /// Creates an [ApiResponse] from a JSON map.
  ///
  /// [fromJsonT] converts the raw `data` map into the desired type [T].
  /// If `data` is absent or `null`, [ApiResponse.data] will be `null`.
  ///
  /// Supports two field-naming conventions from Tieba APIs:
  /// - `errno` / `errmsg`
  /// - `error_code` / `error_msg`
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> json) fromJsonT,
  ) {
    // Resolve error code from either naming convention.
    final errorCode =
        _parseInt(json['errno'] ?? json['error_code'] ?? json['no']);

    // Resolve error message from either naming convention.
    final errorMsg = (json['errmsg'] ??
            json['error_msg'] ??
            json['error'] ??
            '') as String;

    // Deserialize the data payload if present.
    T? data;
    final rawData = json['data'];
    if (rawData != null && rawData is Map<String, dynamic>) {
      try {
        data = fromJsonT(rawData);
      } catch (_) {
        // If deserialization fails, leave data as null.
        data = null;
      }
    }

    return ApiResponse<T>(
      errorCode: errorCode,
      errorMsg: errorMsg,
      data: data,
    );
  }

  /// Creates an [ApiResponse] directly from the top-level JSON when the
  /// response body itself *is* the data (no wrapping `data` field).
  ///
  /// This is useful for endpoints that embed error info alongside the
  /// payload at the same level (e.g., pb page responses).
  factory ApiResponse.fromJsonFlat(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> json) fromJsonT,
  ) {
    final errorCode =
        _parseInt(json['errno'] ?? json['error_code'] ?? json['no']);
    final errorMsg = (json['errmsg'] ??
            json['error_msg'] ??
            json['error'] ??
            '') as String;

    T? data;
    if (errorCode == 0) {
      try {
        data = fromJsonT(json);
      } catch (_) {
        data = null;
      }
    }

    return ApiResponse<T>(
      errorCode: errorCode,
      errorMsg: errorMsg,
      data: data,
    );
  }

  /// Convenience factory for representing a client-side or network error
  /// without any JSON to parse.
  factory ApiResponse.error(int code, String message) =>
      ApiResponse<T>(errorCode: code, errorMsg: message);

  /// Convenience factory for a successful response with pre-parsed data.
  factory ApiResponse.success(T data) =>
      ApiResponse<T>(errorCode: 0, errorMsg: '', data: data);

  Map<String, dynamic> toJson(Map<String, dynamic> Function(T value)? toJsonT) => {
        'error_code': errorCode,
        'error_msg': errorMsg,
        if (data != null && toJsonT != null) 'data': toJsonT(data as T),
      };

  @override
  String toString() =>
      'ApiResponse(errorCode: $errorCode, errorMsg: $errorMsg, '
      'hasData: ${data != null})';
}

/// Safely parses an int from a value that may be [int], [String], or `null`.
int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}
