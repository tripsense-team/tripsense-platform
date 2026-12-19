import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/gateway_client.dart';
import '../../../core/network/json_read.dart';
import '../domain/reservations.dart';

final reservationsRepositoryProvider = Provider<ReservationsRepository>(
  (ref) => ReservationsRepositoryImpl(ref.watch(gatewayClientProvider)),
);

num _num(Object? v, [num fallback = 0]) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? fallback;
  return fallback;
}

DateTime _date(Object? v) => readDate(v) ?? DateTime.now();

HotelBooking hotelBookingFromJson(Map<String, dynamic> j) => HotelBooking(
  id: readString(j['id']),
  hotelName: readString(j['property_name'], readString(j['propertyName'])),
  roomName: readString(j['room_name'], readString(j['roomName'])),
  checkIn: _date(j['check_in'] ?? j['checkIn']),
  checkOut: _date(j['check_out'] ?? j['checkOut']),
  quantity: readInt(j['quantity']) ?? 1,
  guests: readInt(j['guests']) ?? 1,
  total: _num(j['total']),
  status: readString(j['status']),
  expiresAt: readDate(j['expires_at'] ?? j['expiresAt']),
  freeCancellationUntil: readDate(
    j['free_cancellation_until'] ?? j['freeCancellationUntil'],
  ),
  paymentMethod: readText(j['payment_method'] ?? j['paymentMethod']),
  version: readInt(j['version']),
  voucherCode: readText(j['voucher_code'] ?? j['voucherCode']),
  discountAmount: _num(j['discount_amount'] ?? j['discountAmount']),
  tripId: readText(j['trip_id'] ?? j['tripId']),
);

RestaurantRequest _restaurantRequest(Map<String, dynamic> j) =>
    RestaurantRequest(
      id: readString(j['id']),
      businessName: readString(j['businessName']),
      startAt: _date(j['startAt']),
      adults: readInt(j['adults']) ?? 1,
      children: readInt(j['children']) ?? 0,
      state: readString(j['state']),
      notes: readText(j['notes']),
      decisionReason: readText(j['decisionReason']),
      version: readInt(j['version']) ?? 0,
      tripId: readText(j['tripId']),
    );

RestaurantListing _restaurant(Map<String, dynamic> j) => RestaurantListing(
  id: readString(j['id']),
  name: readString(j['displayName']),
  address: readText(j['address']),
  destination: readText(j['destination']),
  openingHours: readText(j['openingHours']),
  cuisine: readStrings(j['cuisineTags']),
  phone: readText(j['publicPhone']),
  verified: readBool(j['verifiedPartner']),
  menu: [
    for (final m in readMaps(j['menu']))
      if (readBool(m['available'], fallback: true))
        MenuItem(
          name: readString(m['name']),
          price: _num(m['price']),
          category: readText(m['category']),
          description: readText(m['description']),
          imageUrl: readText(m['imageUrl']),
        ),
  ],
);

GuideProfile _guide(Map<String, dynamic> j) {
  final price = readMap(j['indicativePrice']);
  return GuideProfile(
    businessId: readString(j['businessId']),
    name: readString(j['displayName']),
    bio: readText(j['bio']),
    languages: [
      for (final l in readMaps(j['languages'])) readString(l['code']),
    ],
    yearsExperience: readInt(j['yearsExperience']),
    priceAmount: price == null ? null : _num(price['amount']),
    priceUnit: readText(price?['unit']),
    promotions: [
      for (final p in readMaps(j['promotions']))
        GuidePromotion(
          id: readString(p['promotionId'], readString(p['id'])),
          revisionId: readString(p['approvedRevisionId']),
          title: readString(p['title']),
          summary: readText(p['summary']),
          areaId: readString(p['areaId']),
          topicIds: readStrings(p['topicIds']),
          priceAmount: p['indicativePriceAmount'] == null
              ? null
              : _num(p['indicativePriceAmount']),
          priceUnit: readText(p['indicativePriceUnit']),
          canRequest: readBool(p['canRequestInquiry'], fallback: true),
        ),
    ],
  );
}

GuideInquiry _inquiry(Map<String, dynamic> j) {
  final req = readMap(j['currentRequirements']);
  return GuideInquiry(
    id: readString(j['id']),
    guideBusinessId: readString(j['guideBusinessId']),
    state: readString(j['state']),
    createdAt: _date(j['createdAt']),
    goals: readText(req?['goals']),
    dateFrom: readDate(req?['dateFrom']),
    dateTo: readDate(req?['dateTo']),
    version: readInt(j['version']) ?? 0,
    entries: [
      for (final e in readMaps(j['entries']))
        readString(e['message'], readString(e['type'])),
    ],
  );
}

RentalItem _rentalItem(Map<String, dynamic> j) => RentalItem(
  id: readString(j['id']),
  businessId: readString(j['businessId']),
  name: readString(j['name']),
  pricePerDay: _num(j['pricePerDay']),
  category: readText(j['category']),
  description: readText(j['description']),
  thumbnailUrl: readText(j['thumbnailUrl']),
  depositAmount: j['depositAmount'] == null ? null : _num(j['depositAmount']),
  deliveryAvailable:
      readBool(j['deliveryAvailable']) ||
      j['pickupOption'] == 'DOOR_DELIVERY' ||
      j['pickupOption'] == 'BOTH',
  deliveryFee: j['deliveryFee'] == null ? null : _num(j['deliveryFee']),
  storePickupAvailable: j['pickupOption'] != 'DOOR_DELIVERY',
);

RentalBooking _rental(Map<String, dynamic> j) => RentalBooking(
  id: readString(j['id']),
  code: readString(j['bookingCode']),
  itemName: readString(j['rentalItemName']),
  pickupAt: _date(j['pickupAt']),
  returnAt: _date(j['returnAt']),
  quantity: readInt(j['quantity']) ?? 1,
  total: _num(j['totalAmount']),
  status: readString(j['status']),
  tripId: readText(j['tripId']),
);

SupportCase _case(Map<String, dynamic> j) => SupportCase(
  id: readString(j['id']),
  resourceType: readString(j['resourceType']),
  category: readString(j['category']),
  state: readString(j['state']),
  createdAt: _date(j['createdAt']),
  reason: readText(j['reason']),
  resolutionNote: readText(j['resolutionNote']),
);

class ReservationsRepositoryImpl implements ReservationsRepository {
  ReservationsRepositoryImpl(this._dio);

  final Dio _dio;

  Object? _data(Response<Map<String, dynamic>> r) => r.data?['data'];

  String _id(String value) => Uri.encodeComponent(value);

  // ---- Hotels
  @override
  Future<List<HotelOffer>> searchHotels(HotelSearch s) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/hotels/search',
      queryParameters: {
        'destination': s.destination.trim().isEmpty ? 'all' : s.destination,
        'checkIn': formatApiDate(s.checkIn),
        'checkOut': formatApiDate(s.checkOut),
        'guests': s.guests,
        'quantity': s.rooms,
      },
    );
    return [
      for (final o in readMaps(_data(response)))
        HotelOffer(
          propertyId: readString(o['property_id']),
          roomTypeId: readString(o['room_type_id']),
          hotelName: readString(o['name']),
          roomName: readString(o['room_name']),
          total: _num(o['total']),
          capacity: readInt(o['capacity']) ?? 1,
          availableRooms: readInt(o['available_rooms']) ?? 0,
          address: readText(o['address']),
          destination: readText(o['destination']),
          currency: readString(o['currency'], 'VND'),
        ),
    ];
  });

  @override
  Future<HotelBooking> holdRoom(
    HotelOffer offer,
    HotelSearch s,
    String idempotencyKey,
  ) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/hotels/holds',
      data: {
        'roomTypeId': offer.roomTypeId,
        'checkIn': formatApiDate(s.checkIn),
        'checkOut': formatApiDate(s.checkOut),
        'quantity': s.rooms,
        'guests': s.guests,
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return hotelBookingFromJson(readMap(_data(response)) ?? const {});
  });

  @override
  Future<List<HotelBooking>> hotelBookings() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/hotels/bookings',
    );
    return [for (final b in readMaps(_data(response))) hotelBookingFromJson(b)];
  });

  @override
  Future<HotelBooking> hotelBooking(String id) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/hotels/bookings/${_id(id)}',
    );
    return hotelBookingFromJson(readMap(_data(response)) ?? const {});
  });

  @override
  Future<void> cancelHotelBooking(HotelBooking booking) => guardApi(
    () => _dio.post<Object?>('/api/hotels/bookings/${_id(booking.id)}/cancel'),
  );

  @override
  Future<List<HotelVoucher>> availableVouchers() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/hotels/vouchers/available',
    );
    return [
      for (final v in readMaps(_data(response)))
        HotelVoucher(
          code: readString(v['code']),
          title: readString(v['title']),
          description: readText(v['description']),
          minOrder: v['min_order_amount'] == null
              ? null
              : _num(v['min_order_amount']),
        ),
    ];
  });

  @override
  Future<void> applyVoucher(String bookingId, String code) => guardApi(
    () => _dio.post<Object?>(
      '/api/hotels/bookings/${_id(bookingId)}/voucher',
      data: {'code': code},
    ),
  );

  @override
  Future<void> removeVoucher(String bookingId) => guardApi(
    () =>
        _dio.delete<Object?>('/api/hotels/bookings/${_id(bookingId)}/voucher'),
  );

  // ---- Restaurants
  @override
  Future<List<RestaurantListing>> restaurants({String? query}) =>
      guardApi(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/api/public/restaurants',
          queryParameters: {
            if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
          },
        );
        return [for (final r in readMaps(_data(response))) _restaurant(r)];
      });

  @override
  Future<RestaurantListing> restaurant(String id) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/public/restaurants/${_id(id)}',
    );
    return _restaurant(readMap(_data(response)) ?? const {});
  });

  @override
  Future<List<RestaurantSlot>> restaurantSlots(
    String id,
    DateTime date,
    int partySize,
  ) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/restaurants/${_id(id)}/availability',
      queryParameters: {'date': formatApiDate(date), 'partySize': partySize},
    );
    final data = readMap(_data(response)) ?? const {};
    return [
      for (final s in readMaps(data['slots']))
        RestaurantSlot(
          startsAt: _date(s['startsAt']),
          available: readBool(s['available']),
        ),
    ];
  });

  @override
  Future<RestaurantRequest> requestTable({
    required String businessId,
    required DateTime startAt,
    required int adults,
    required int children,
    String? notes,
    required String idempotencyKey,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/restaurants/${_id(businessId)}/reservation-requests',
      data: compact({
        'startAt': startAt.toUtc().toIso8601String(),
        'timeZone': 'Asia/Ho_Chi_Minh',
        'adults': adults,
        'children': children,
        'notes': notes == null || notes.trim().isEmpty ? null : notes.trim(),
      }),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return _restaurantRequest(readMap(_data(response)) ?? const {});
  });

  @override
  Future<List<RestaurantRequest>> myRestaurantRequests() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/me/restaurant-reservation-requests',
    );
    // This list is the only paged one here: `data.content`.
    final data = _data(response);
    final rows = data is Map ? data['content'] : data;
    return [for (final r in readMaps(rows)) _restaurantRequest(r)];
  });

  @override
  Future<void> cancelRestaurantRequest(RestaurantRequest request) => guardApi(
    () => _dio.post<Object?>(
      '/api/restaurant-reservation-requests/${_id(request.id)}/cancel',
      data: {'expectedVersion': request.version},
    ),
  );

  // ---- Guides
  @override
  Future<GuideTaxonomy> guideTaxonomy() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/guide-taxonomy',
    );
    final data = readMap(_data(response)) ?? const {};
    List<TaxonomyItem> items(Object? raw) => [
      for (final i in readMaps(raw))
        TaxonomyItem(
          id: readString(i['id']),
          labelVi: readString(i['labelVi'], readString(i['id'])),
          labelEn: readString(i['labelEn'], readString(i['id'])),
        ),
    ];
    return GuideTaxonomy(
      areas: items(data['areas']),
      topics: items(data['topics']),
      languages: items(data['languages']),
    );
  });

  @override
  Future<List<GuideProfile>> guides({
    GuideFilter filter = const GuideFilter(),
  }) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/guides',
      queryParameters: {
        'areaId': ?filter.areaId,
        if (filter.topicId != null) 'topicIds': [filter.topicId],
        'language': ?filter.language,
      },
    );
    return [for (final g in readMaps(_data(response))) _guide(g)];
  });

  @override
  Future<GuideProfile> guide(String id) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/guides/${_id(id)}',
    );
    return _guide(readMap(_data(response)) ?? const {});
  });

  @override
  Future<GuideInquiry> createInquiry(
    String guideBusinessId,
    GuideInquiryDraft d,
  ) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/guides/${_id(guideBusinessId)}/inquiries',
      data: compact({
        'promotionId': d.promotion.id,
        'expectedSourceRevisionId': d.promotion.revisionId,
        'areaId': d.promotion.areaId,
        'topicIds': d.promotion.topicIds.isEmpty
            ? ['general']
            : d.promotion.topicIds,
        'languageCode': 'vi',
        'dateFrom': formatApiDate(d.dateFrom),
        'dateTo': formatApiDate(d.dateTo),
        'timeZone': 'Asia/Ho_Chi_Minh',
        'durationMinutes': d.durationMinutes,
        'adults': d.adults,
        'children': d.children,
        'goals': d.goals.trim(),
        'supportNotes': d.supportNotes == null || d.supportNotes!.trim().isEmpty
            ? null
            : d.supportNotes!.trim(),
        if (d.minBudgetVnd != null && d.maxBudgetVnd != null)
          'budgetVnd': {'minVnd': d.minBudgetVnd, 'maxVnd': d.maxBudgetVnd},
      }),
    );
    return _inquiry(readMap(_data(response)) ?? const {});
  });

  @override
  Future<List<GuideInquiry>> myInquiries() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/me/guide-inquiries',
    );
    return [for (final i in readMaps(_data(response))) _inquiry(i)];
  });

  @override
  Future<GuideInquiry> inquiry(String id) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/guide-inquiries/${_id(id)}',
    );
    return _inquiry(readMap(_data(response)) ?? const {});
  });

  @override
  Future<void> withdrawInquiry(GuideInquiry inquiry) => guardApi(
    () => _dio.post<Object?>(
      '/api/guide-inquiries/${_id(inquiry.id)}/withdraw',
      data: {'expectedVersion': inquiry.version},
    ),
  );

  // ---- Rentals
  @override
  Future<List<RentalItem>> rentalItems({String? query}) => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/rental-items',
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
      },
    );
    return [for (final i in readMaps(_data(response))) _rentalItem(i)];
  });

  @override
  Future<RentalBooking> bookRental(RentalDraft d) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/rental-bookings',
      data: compact({
        'businessId': d.item.businessId,
        'rentalItemId': d.item.id,
        'pickupAt': d.pickupAt.toUtc().toIso8601String(),
        'returnAt': d.returnAt.toUtc().toIso8601String(),
        'quantity': d.quantity,
        'pickupOption': d.deliveryAddress == null
            ? 'STORE_PICKUP'
            : 'DOOR_DELIVERY',
        'deliveryAddress': d.deliveryAddress?.trim(),
        'customerName': d.customerName.trim(),
        'customerPhone': d.customerPhone.trim(),
        'customerNote': d.note == null || d.note!.trim().isEmpty
            ? null
            : d.note!.trim(),
      }),
    );
    return _rental(readMap(_data(response)) ?? const {});
  });

  @override
  Future<List<RentalBooking>> myRentals() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/rental-bookings/my',
    );
    return [for (final r in readMaps(_data(response))) _rental(r)];
  });

  @override
  Future<void> cancelRental(String id) => guardApi(
    () => _dio.post<Object?>(
      '/api/rental-bookings/${_id(id)}/cancel',
      data: {'reason': 'Customer cancelled'},
    ),
  );

  // ---- Support
  @override
  Future<List<SupportCase>> supportCases() => guardApi(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/me/partner-support-cases',
    );
    return [for (final c in readMaps(_data(response))) _case(c)];
  });

  @override
  Future<SupportCase> createSupportCase({
    required String resourceType,
    required String resourceId,
    required String category,
    required String reason,
  }) => guardApi(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/partner-support-cases',
      data: {
        'resourceType': resourceType,
        'resourceId': resourceId,
        'category': category,
        'reason': reason.trim(),
      },
    );
    return _case(readMap(_data(response)) ?? const {});
  });
}
