import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:santo_hotel/core/storage/preferences.dart';
import 'package:santo_hotel/core/theme/app_theme.dart';
import 'package:santo_hotel/models/catalog.dart';
import 'package:santo_hotel/providers/app_providers.dart';
import 'package:santo_hotel/screens/contact/contact_screen.dart';
import 'package:santo_hotel/screens/home/home_screen.dart';
import 'package:santo_hotel/screens/hotel/hotel_screen.dart';
import 'package:santo_hotel/screens/offers/offers_screen.dart';
import 'package:santo_hotel/screens/rooms/rooms_screen.dart';

CatalogData _catalog() => CatalogData(
  hotel: const Hotel(id: 'h1', slug: 'santo-hotel', name: 'Santo Hotel'),
  rooms: [
    const RoomType(
      id: 'r1',
      slug: 'deluxe-room',
      name: 'Deluxe Room',
      description: 'A calm, considered room.',
      maxAdults: 2,
      maxChildren: 1,
      basePrice: '144000',
      images: <String>[],
      amenities: <String>['Wi-Fi', 'Air conditioning'],
      totalRooms: 6,
      isSuite: false,
      bed: 'Queen bed',
    ),
    const RoomType(
      id: 'r2',
      slug: 'executive-suite',
      name: 'Executive Suite',
      description: 'Room to spread out.',
      maxAdults: 3,
      maxChildren: 2,
      basePrice: '240000',
      images: <String>[],
      amenities: <String>['Wi-Fi', 'Living area'],
      totalRooms: 3,
      isSuite: true,
      bed: 'King bed',
    ),
  ],
  inventory: const [],
  content: const {},
  gallery: const ['/images/santo-lobby.jpg'],
);

/// Pumps [child] inside a themed app at [logicalSize] with a canned catalog.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Size logicalSize,
  Future<CatalogData>? catalog,
}) async {
  tester.view.physicalSize = Size(
    logicalSize.width * tester.view.devicePixelRatio,
    logicalSize.height * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final preferences = await Preferences.load();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        catalogProvider.overrideWith(
          (ref) => catalog ?? Future<CatalogData>.value(_catalog()),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: child),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Drags the page down in steps, failing on any layout exception.
Future<void> _scrollWholePage(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
  }
}

void main() {
  group('Home', () {
    testWidgets('renders its sections on an Android phone', (tester) async {
      await _pump(
        tester,
        const HomeScreen(),
        logicalSize: const Size(390, 844),
      );

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('A space to call your own.'), findsOneWidget);

      // First scroll brings the featured rooms into view.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -650));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Deluxe Room'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Walk the rest of the page: every section must lay out at phone width
      // without a RenderFlex overflow or any other layout exception.
      await _scrollWholePage(tester);

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(
        scrollable.position.pixels,
        moreOrLessEquals(scrollable.position.maxScrollExtent, epsilon: 1),
      );
    });

    testWidgets('renders its sections on a Windows desktop window', (
      tester,
    ) async {
      await _pump(
        tester,
        const HomeScreen(),
        logicalSize: const Size(1280, 800),
      );

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('A space to call your own.'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -650));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Deluxe Room'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _scrollWholePage(tester);
    });

    testWidgets('offers a way out when the server never answers', (
      tester,
    ) async {
      final pending = Completer<CatalogData>();
      await _pump(
        tester,
        const HomeScreen(),
        logicalSize: const Size(390, 844),
        catalog: pending.future,
      );

      // Bring the rooms section into view first: slivers below the fold are
      // not built until they are scrolled near.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 350));

      // Still loading after a moment: skeleton only, no notice yet.
      expect(find.text('Still connecting…'), findsNothing);

      await tester.pump(const Duration(seconds: 10));
      await tester.pump();

      expect(find.text('Still connecting…'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Server settings'), findsOneWidget);
    });
  });

  group('Rooms', () {
    testWidgets('lists rooms without overflow on a phone', (tester) async {
      await _pump(
        tester,
        const RoomsScreen(),
        logicalSize: const Size(390, 844),
      );

      expect(find.byType(RoomsScreen), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Deluxe Room'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _scrollWholePage(tester);
    });

    testWidgets('grids rooms without overflow on a desktop window', (
      tester,
    ) async {
      await _pump(
        tester,
        const RoomsScreen(),
        logicalSize: const Size(1280, 800),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Deluxe Room'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _scrollWholePage(tester);
    });
  });

  group('Hotel, Contact and Offers', () {
    const screens = <String, Widget>{
      'Hotel': HotelScreen(),
      'Contact': ContactScreen(),
      'Offers': OffersScreen(),
    };

    screens.forEach((name, screen) {
      testWidgets('$name fits a phone and a desktop window', (tester) async {
        await _pump(tester, screen, logicalSize: const Size(390, 844));
        expect(tester.takeException(), isNull);
        await _scrollWholePage(tester);

        await _pump(tester, screen, logicalSize: const Size(1280, 800));
        expect(tester.takeException(), isNull);
        await _scrollWholePage(tester);
      });
    });
  });
}
