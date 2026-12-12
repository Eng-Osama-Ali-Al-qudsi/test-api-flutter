import 'package:dio/dio.dart';

class ApiFailure implements Exception {
  const ApiFailure(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });
  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  @override
  String toString() => message;
}

abstract final class ApiErrorHandler {
  static ApiFailure parse(Object error) {
    if (error is ApiFailure) return error;
    if (error is FormatException) {
      return const ApiFailure('Unexpected server response format.');
    }
    if (error is! DioException) {
      return const ApiFailure('Something went wrong. Please try again.');
    }
    final code = error.response?.statusCode;
    final data = error.response?.data;
    final fields = <String, List<String>>{};
    String? message;
    if (data is Map) {
      final errors = data['errors'] ?? data['Errors'];
      if (errors is Map) {
        for (final entry in errors.entries) {
          fields[entry.key.toString()] = entry.value is List
              ? (entry.value as List).map((e) => e.toString()).toList()
              : [entry.value.toString()];
        }
      } else if (errors is List) {
        fields['validation'] = errors
            .map(
              (e) => e is Map
                  ? (e['description'] ?? e['message'] ?? 'Validation failed')
                        .toString()
                  : e.toString(),
            )
            .toList();
      }
      final detail = data['detail'] ?? data['message'] ?? data['title'];
      if (detail is String && detail.trim().isNotEmpty) message = detail;
    }
    if (fields.isNotEmpty) message = fields.values.expand((e) => e).join('\n');
    if (message != null) {
      return ApiFailure(message, statusCode: code, fieldErrors: fields);
    }
    if (code != null) {
      return ApiFailure(switch (code) {
        400 => 'Check the submitted information.',
        401 => 'Invalid credentials or expired session. Please sign in.',
        403 => 'You do not have permission to perform this action.',
        404 => 'The requested resource was not found.',
        409 => 'This record conflicts with an existing record.',
        422 => 'The submitted information is invalid.',
        429 => 'Too many requests. Please try again later.',
        >= 500 => 'The server is temporarily unavailable.',
        _ => 'Request failed (HTTP $code).',
      }, statusCode: code);
    }
    return ApiFailure(switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => 'The request timed out. Try again.',
      DioExceptionType.connectionError =>
        'Cannot connect to the API. Check the network and server URL.',
      DioExceptionType.badCertificate =>
        'The server certificate could not be verified.',
      DioExceptionType.cancel => 'The request was cancelled.',
      _ => 'Network request failed. Check your connection.',
    });
  }
}
