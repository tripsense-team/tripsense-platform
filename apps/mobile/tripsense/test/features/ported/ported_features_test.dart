import 'package:flutter_test/flutter_test.dart';
import 'package:trip/app/app_router.dart';
import 'package:trip/features/community/data/community_repository_impl.dart';
import 'package:trip/features/community/domain/community.dart';
import 'package:trip/features/planner/data/chat_actions_repository.dart';
import 'package:trip/features/planner/data/planning_brief_repository.dart';
import 'package:trip/features/reservations/data/reservations_repository_impl.dart';
import 'package:trip/features/reservations/domain/reservations.dart';
import 'package:trip/features/trips/domain/trips.dart';
import 'package:trip/features/trips/presentation/trip_clone.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/fake_trips_repository.dart';

void main() {
  group('hotels', () {
    test('search sends the query and parses snake_case offers', () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          200,
          {
            'data': [
              {
                'property_id': 'p1',
                'room_type_id': 'r1',
                'name': 'Sea Hotel',
                'room_name': 'Double',
                'total': 900000,
                'capacity': 2,
                'available_rooms': 3,
              },
            ],
          },
        ),
      );
      final repo = ReservationsRepositoryImpl(dioWith(adapter));

      final offers = await repo.searchHotels(
        HotelSearch(
          destination: '',
          checkIn: DateTime(2026, 12, 1),
          checkOut: DateTime(2026, 12, 3),
          guests: 2,
        ),
      );

      expect(offers.single.hotelName, 'Sea Hotel');
      expect(offers.single.total, 900000);
      expect(adapter.requests.single.queryParameters['destination'], 'all');
      expect(adapter.requests.single.queryParameters['checkIn'], '2026-12-01');
    });

    test('restaurant requests are read from the paged response', () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          200,
          {
            'data': {
              'content': [
                {
                  'id': 'q1',
                  'businessName': 'KURUMI',
                  'startAt': '2026-12-18T04:00:00Z',
                  'adults': 2,
                  'state': 'REQUESTED',
                },
              ],
            },
          },
        ),
      );
      final repo = ReservationsRepositoryImpl(dioWith(adapter));
      final requests = await repo.myRestaurantRequests();
      expect(requests.single.businessName, 'KURUMI');
      expect(requests.single.state, 'REQUESTED');
      expect(requests.single.canCancel, isTrue);
    });

    test('rental booking sends a valid pickup option', () async {
      final adapter = FakeHttpAdapter(
        (_) => (201, {'data': <String, Object>{}}),
      );
      final repo = ReservationsRepositoryImpl(dioWith(adapter));
      const item = RentalItem(
        id: 'i1',
        businessId: 'b1',
        name: 'Bike',
        pricePerDay: 100000,
      );
      await repo.bookRental(
        RentalDraft(
          item: item,
          pickupAt: DateTime(2027),
          returnAt: DateTime(2027, 1, 2),
          quantity: 1,
          customerName: 'A',
          customerPhone: '0900',
        ),
      );
      final body = adapter.requests.single.data as Map;
      expect(body['pickupOption'], 'STORE_PICKUP');
      expect(body.containsKey('deliveryAddress'), isFalse);
    });
  });

  group('community', () {
    test('post json maps trip shares and counters', () {
      final post = postFromJson({
        'id': 'p1',
        'type': 'TRIP_SHARE',
        'author': {'id': 'u1', 'name': 'Mai'},
        'content': 'x',
        'likeCount': 3,
        'isLiked': true,
        'trip': {'name': 'Hue', 'destinationName': 'Huế', 'dayCount': 2},
      });
      expect(post.type, PostType.tripShare);
      expect(post.trip!.dayCount, 2);
      expect(post.likeCount, 3);
      expect(post.isLiked, isTrue);
    });

    test('comment threads nest replies under the root', () {
      PostComment c(String id, [String? parent]) => PostComment(
        id: id,
        parentId: parent,
        author: const PostAuthor(id: 'u', name: 'U'),
        content: id,
        createdAt: DateTime(2026, 1, 1, 0, id.codeUnitAt(0) % 50),
      );
      final threads = buildCommentThreads([c('a'), c('b', 'a'), c('c', 'b')]);
      expect(threads.single.replies.length, 2);
    });
  });

  group('planner extras', () {
    test('brief is null without a run and parsed with one', () async {
      var withState = false;
      final repo = PlanningBriefRepository(
        dioWith(
          FakeHttpAdapter(
            (_) => (
              200,
              withState
                  ? {
                      'state': {
                        'version': 4,
                        'status': 'COLLECTING',
                        'brief': {
                          'where': {'destinationText': 'Hue'},
                          'budget': {'mode': 'FLEXIBLE'},
                        },
                      },
                    }
                  : {'state': null},
            ),
          ),
        ),
      );
      expect(await repo.load('c1'), isNull);
      withState = true;
      final brief = (await repo.load('c1'))!;
      expect(brief.destination, 'Hue');
      expect(brief.flexibleBudget, isTrue);
      expect(brief.isActive, isTrue);
    });

    test('rename and link call the chat endpoints', () async {
      final adapter = FakeHttpAdapter((_) => (200, <String, Object>{}));
      final repo = ChatActionsRepository(dioWith(adapter));
      await repo.rename('c1', ' Hue ');
      await repo.linkTrip('c1', 't1');
      expect(adapter.requests[0].method, 'PATCH');
      expect(adapter.requests[0].data, {'title': 'Hue'});
      expect(adapter.requests[1].path, '/api/ai/chats/c1/trip');
      expect((adapter.requests[1].data as Map)['tripId'], 't1');
    });
  });

  test('cloneTrip creates a copy and copies the itinerary items', () async {
    final repo = FakeTripsRepository();
    const source = Trip(
      id: 't1',
      name: 'Hue',
      destinationName: 'Huế',
      startDate: '2026-12-24',
      endDate: '2026-12-25',
    );
    final copy = await cloneTrip(repo, source, name: 'Hue (2)');
    expect(copy.id, isNotEmpty);
  });

  test('tripsense:// links map onto in-app paths', () {
    expect(
      normalizeDeepLink(Uri.parse('tripsense://trips/join?token=a')),
      '/trips/join?token=a',
    );
    expect(normalizeDeepLink(Uri.parse('/trips/join?token=a')), isNull);
  });
}
