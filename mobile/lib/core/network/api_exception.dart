import 'package:dio/dio.dart';

class ApiException implements Exception {
  ApiException({
    required this.message,
    this.code = 'internal',
    this.statusCode,
    this.fieldErrors = const {},
    this.isNetworkError = false,
  });

  final String message;
  final String code;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  final bool isNetworkError;

  bool get isUnauthenticated => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;

  static ApiException fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      final timedOut =
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout;
      return ApiException(
        message: timedOut
            ? 'The hotel server took too long to respond. Please try again.'
            : 'No connection to the hotel server. Check your internet connection and the server address in Profile.',
        code: timedOut ? 'timeout' : 'network',
        isNetworkError: true,
      );
    }

    final data = response.data;
    final body = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};
    final code = (body['error'] ?? body['code'] ?? 'internal').toString();
    final message = (body['message'] as String?) ?? _messageFor(code);
    final fields = <String, List<String>>{};
    final issues = body['issues'];
    if (issues is Map) {
      for (final entry in issues.entries) {
        final value = entry.value;
        if (value is List) {
          fields[entry.key.toString()] = value
              .map((item) => item.toString())
              .toList();
        }
      }
    }
    return ApiException(
      message: message,
      code: code,
      statusCode: response.statusCode,
      fieldErrors: fields,
    );
  }

  static String _messageFor(String code) {
    switch (code) {
      case 'invalid_credentials':
        return 'That email and password do not match.';
      case 'rate_limited':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'email_taken':
        return 'An account with that email already exists.';
      case 'guest_accounts_disabled':
        return 'Guest sign-up is currently closed. You can still book as a guest.';
      case 'unauthenticated':
        return 'Please sign in to continue.';
      case 'session_invalid':
      case 'session_expired':
        return 'Your session has expired. Please sign in again.';
      case 'forbidden':
      case 'role_not_allowed':
      case 'permission_denied':
        return 'Your account does not have access to this area.';
      case 'invalid_body':
        return 'Please check the form and try again.';
      case 'price_changed':
        return 'The price changed while you were booking. Review the new total and try again.';
      case 'unavailable':
      case 'stay_overlap':
      case 'room_unavailable':
      case 'capacity_exceeded':
        return 'Those rooms are no longer available for the selected dates.';
      case 'account_required':
        return 'Please sign in to complete this booking.';
      case 'check_in_past':
        return 'The check-in date has already passed.';
      case 'promotion_not_found':
        return 'That promotion code does not exist.';
      case 'promotion_inactive':
        return 'That promotion is not currently active.';
      case 'promotion_expired':
        return 'That promotion is no longer valid.';
      case 'promotion_exhausted':
        return 'That promotion has been fully redeemed.';
      case 'too_many_rooms':
        return 'Too many rooms were selected for one reservation.';
      case 'stay_too_long':
        return 'Stays are limited to 60 nights.';
      case 'invalid_date_range':
        return 'Check-out must be after check-in.';
      case 'already_paid':
        return 'This reservation is already paid.';
      case 'not_found':
        return 'We could not find that reservation.';
      case 'database_unavailable':
        return 'The hotel system is temporarily unavailable.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
