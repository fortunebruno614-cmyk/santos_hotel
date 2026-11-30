import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/brand_mark.dart';
import '../screens/account/account_screen.dart';
import '../screens/account/booking_detail_screen.dart';
import '../screens/account/bookings_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/booking/checkout_screen.dart';
import '../screens/booking/confirmation_screen.dart';
import '../screens/booking/payment_webview_screen.dart';
import '../screens/contact/contact_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/hotel/hotel_screen.dart';
import '../screens/offers/offers_screen.dart';
import '../screens/rooms/room_detail_screen.dart';
import '../screens/rooms/rooms_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/settings/connection_screen.dart';
import '../screens/staff/staff_screen.dart';
import '../screens/staff/staff_booking_screen.dart';
import '../screens/shell/main_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _homeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _roomsKey = GlobalKey<NavigatorState>(debugLabel: 'rooms');
final _offersKey = GlobalKey<NavigatorState>(debugLabel: 'offers');
final _accountKey = GlobalKey<NavigatorState>(debugLabel: 'account');

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    debugLogDiagnostics: false,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeKey,
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _roomsKey,
            routes: [
              GoRoute(
                path: '/rooms',
                builder: (context, state) =>
                    RoomsScreen(filter: state.uri.queryParameters['filter']),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _offersKey,
            routes: [
              GoRoute(
                path: '/offers',
                builder: (context, state) => const OffersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _accountKey,
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/room/:slug',
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return RoomDetailScreen(
            slug: state.pathParameters['slug'] ?? '',
            checkIn: q['checkIn'],
            checkOut: q['checkOut'],
            adults: int.tryParse(q['adults'] ?? '') ?? 2,
            children: int.tryParse(q['children'] ?? '') ?? 0,
            rooms: int.tryParse(q['rooms'] ?? '') ?? 1,
          );
        },
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return SearchScreen(
            checkIn: q['checkIn'],
            checkOut: q['checkOut'],
            adults: int.tryParse(q['adults'] ?? '') ?? 2,
            children: int.tryParse(q['children'] ?? '') ?? 0,
            rooms: int.tryParse(q['rooms'] ?? '') ?? 1,
          );
        },
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final roomIds = (q['roomIds'] ?? '')
              .split(',')
              .where((id) => id.isNotEmpty)
              .toList();
          return CheckoutScreen(
            checkIn: q['checkIn'] ?? '',
            checkOut: q['checkOut'] ?? '',
            adults: int.tryParse(q['adults'] ?? '') ?? 2,
            children: int.tryParse(q['children'] ?? '') ?? 0,
            roomIds: roomIds,
            promotionCode: q['promotionCode'],
          );
        },
      ),
      GoRoute(
        path: '/confirmation/:reference',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => ConfirmationScreen(
          reference: state.pathParameters['reference'] ?? '',
        ),
      ),
      GoRoute(
        path: '/pay/:reference',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PaymentWebViewScreen(
          reference: state.pathParameters['reference'] ?? '',
          bookingId: state.uri.queryParameters['bookingId'],
          externalUrl: state.uri.queryParameters['url'],
        ),
      ),
      GoRoute(
        path: '/bookings',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const BookingsScreen(),
      ),
      GoRoute(
        path: '/booking/:reference',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => BookingDetailScreen(
          reference: state.pathParameters['reference'] ?? '',
        ),
      ),
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            LoginScreen(next: state.uri.queryParameters['next']),
      ),
      GoRoute(
        path: '/signup',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/contact',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ContactScreen(),
      ),
      GoRoute(
        path: '/hotel',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const HotelScreen(),
      ),
      GoRoute(
        path: '/connection',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ConnectionScreen(),
      ),
      GoRoute(
        path: '/staff',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const StaffScreen(),
      ),
      GoRoute(
        path: '/staff/booking/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            StaffBookingScreen(bookingId: state.pathParameters['id'] ?? ''),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(compact: true),
              const SizedBox(height: 26),
              const Text(
                'That page could not be found.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Back to the hotel'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});
