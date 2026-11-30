import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/cookie_jar.dart';
import '../core/storage/preferences.dart';
import '../data/auth_repository.dart';
import '../data/booking_repository.dart';
import '../data/catalog_repository.dart';
import '../data/staff_repository.dart';
import '../models/booking.dart';
import '../models/catalog.dart';
import '../models/user.dart';

/// Overridden in `main()` after SharedPreferences loads.
final preferencesProvider = Provider<Preferences>(
  (ref) => throw StateError('Preferences must be overridden at startup'),
);

final cookieJarProvider = Provider<CookieJar>((ref) => CookieJar());

final apiClientProvider = Provider<ApiClient>(
  (ref) =>
      ApiClient(ref.watch(preferencesProvider), ref.watch(cookieJarProvider)),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(apiClientProvider)),
);

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepository(ref.watch(apiClientProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => StaffRepository(ref.watch(apiClientProvider)),
);

final catalogProvider = FutureProvider<CatalogData>(
  (ref) => ref.watch(catalogRepositoryProvider).catalog(),
);

final roomDetailProvider = FutureProvider.autoDispose
    .family<RoomDetailData, String>(
      (ref, slug) => ref.watch(catalogRepositoryProvider).room(slug),
    );

final availabilityProvider = FutureProvider.autoDispose
    .family<AvailabilityResult, StayQuery>(
      (ref, query) => ref.watch(catalogRepositoryProvider).availability(query),
    );

final availabilityListingProvider = FutureProvider.autoDispose
    .family<AvailabilityListing, StayQuery?>(
      (ref, query) =>
          ref.watch(catalogRepositoryProvider).listing(query: query),
    );

class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() => ref.watch(authRepositoryProvider).me();

  Future<AppUser> login({
    required String email,
    required String password,
    required bool staff,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password, staff: staff);
    state = AsyncData(user);
    return user;
  }

  Future<AppUser> signup({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .signup(
          firstName: firstName,
          lastName: lastName,
          email: email,
          password: password,
        );
    state = AsyncData(user);
    return user;
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
    ref.invalidate(myBookingsProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(authRepositoryProvider).me());
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

final myBookingsProvider = FutureProvider.autoDispose<List<BookingSummaryLite>>(
  (ref) async {
    final user = await ref.watch(authControllerProvider.future);
    if (user == null || !user.isGuest) return const [];
    return ref.watch(bookingRepositoryProvider).myBookings();
  },
);

final reservationProvider = FutureProvider.autoDispose
    .family<BookingEnvelope, String>(
      (ref, reference) =>
          ref.watch(bookingRepositoryProvider).reservation(reference),
    );

final staffOverviewProvider = FutureProvider.autoDispose((ref) async {
  return ref.watch(staffRepositoryProvider).overview();
});

final staffRoomsProvider = FutureProvider.autoDispose((ref) async {
  return ref.watch(staffRepositoryProvider).rooms();
});

class StaffTabController extends Notifier<int> {
  @override
  int build() => 0;

  void set(int index) => state = index;
}

final staffTabProvider = NotifierProvider<StaffTabController, int>(
  StaffTabController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final value = ref.watch(preferencesProvider).themeMode;
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesProvider).setThemeMode(switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class CurrencyController extends Notifier<String> {
  @override
  String build() => ref.watch(preferencesProvider).displayCurrency;

  Future<void> set(String currency) async {
    state = currency;
    await ref.read(preferencesProvider).setDisplayCurrency(currency);
  }
}

final displayCurrencyProvider = NotifierProvider<CurrencyController, String>(
  CurrencyController.new,
);

class BaseUrlController extends Notifier<String> {
  @override
  String build() {
    final preferences = ref.watch(preferencesProvider);
    return preferences.baseUrl ?? AppConfig.apiBaseUrl;
  }

  Future<void> set(String value) async {
    final normalised = AppConfig.normaliseBaseUrl(value);
    state = normalised;
    await ref.read(preferencesProvider).setBaseUrl(normalised);
  }

  Future<void> reset() async {
    state = AppConfig.apiBaseUrl;
    await ref.read(preferencesProvider).setBaseUrl(null);
  }
}

final baseUrlProvider = NotifierProvider<BaseUrlController, String>(
  BaseUrlController.new,
);
