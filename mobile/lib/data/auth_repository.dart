import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<AppUser?> me() async {
    try {
      final json = await _api.get<Map<String, dynamic>>('/api/auth/me');
      final user = json['user'];
      if (user is Map<String, dynamic>) {
        final profile = Map<String, dynamic>.from(user);
        profile['role'] ??= json['role'];
        profile['id'] ??= json['userId'] ?? json['guestId'];
        return AppUser.fromJson(profile);
      }
      return AppUser.fromJson(json);
    } on ApiException catch (error) {
      if (error.isUnauthenticated) return null;
      rethrow;
    }
  }

  Future<AppUser> login({
    required String email,
    required String password,
    required bool staff,
  }) async {
    await _api.post<Map<String, dynamic>>(
      '/api/auth/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
        'kind': staff ? 'staff' : 'guest',
      },
    );
    final user = await me();
    if (user == null) {
      throw ApiException(
        message: 'Signed in, but the profile could not be loaded.',
        code: 'profile_unavailable',
      );
    }
    return user;
  }

  Future<AppUser> signup({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await _api.post<Map<String, dynamic>>(
      '/api/auth/signup',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
    final user = await me();
    if (user == null) {
      throw ApiException(
        message: 'Account created, but the profile could not be loaded.',
        code: 'profile_unavailable',
      );
    }
    return user;
  }

  Future<void> logout() async {
    try {
      await _api.post<Map<String, dynamic>>('/api/auth/logout');
    } finally {
      await _api.clearSession();
    }
  }
}
