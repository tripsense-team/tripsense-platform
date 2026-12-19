// Models and repository contract for hotels, restaurants, guides, rentals and
// support cases (everything a traveler can book or request).

// ---------------------------------------------------------------- Hotels

class HotelOffer {
  const HotelOffer({
    required this.propertyId,
    required this.roomTypeId,
    required this.hotelName,
    required this.roomName,
    required this.total,
    required this.capacity,
    required this.availableRooms,
    this.address,
    this.destination,
    this.currency = 'VND',
  });

  final String propertyId;
  final String roomTypeId;
  final String hotelName;
  final String roomName;
  final num total;
  final int capacity;
  final int availableRooms;
  final String? address;
  final String? destination;
  final String currency;
}

class HotelSearch {
  const HotelSearch({
    required this.destination,
    required this.checkIn,
    required this.checkOut,
    required this.guests,
    this.rooms = 1,
  });

  final String destination;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guests;
  final int rooms;

  int get nights => checkOut.difference(checkIn).inDays;
}

class HotelBooking {
  const HotelBooking({
    required this.id,
    required this.hotelName,
    required this.roomName,
    required this.checkIn,
    required this.checkOut,
    required this.quantity,
    required this.guests,
    required this.total,
    required this.status,
    this.expiresAt,
    this.freeCancellationUntil,
    this.paymentMethod,
    this.version,
    this.voucherCode,
    this.discountAmount,
    this.tripId,
  });

  final String id;
  final String hotelName;
  final String roomName;
  final DateTime checkIn;
  final DateTime checkOut;
  final int quantity;
  final int guests;
  final num total;

  /// HELD, CONFIRMED, CANCELLED, EXPIRED, CHECKED_IN, CHECKED_OUT, NO_SHOW...
  final String status;
  final DateTime? expiresAt;
  final DateTime? freeCancellationUntil;
  final String? paymentMethod;
  final int? version;
  final String? voucherCode;
  final num? discountAmount;
  final String? tripId;

  bool get isHeld => status == 'HELD';
  bool get canCancel => status == 'HELD' || status == 'CONFIRMED';
}

class HotelVoucher {
  const HotelVoucher({
    required this.code,
    required this.title,
    this.description,
    this.minOrder,
  });

  final String code;
  final String title;
  final String? description;
  final num? minOrder;
}

// ----------------------------------------------------------- Restaurants

class MenuItem {
  const MenuItem({
    required this.name,
    required this.price,
    this.category,
    this.description,
    this.imageUrl,
  });

  final String name;
  final num price;
  final String? category;
  final String? description;
  final String? imageUrl;
}

class RestaurantListing {
  const RestaurantListing({
    required this.id,
    required this.name,
    this.address,
    this.destination,
    this.openingHours,
    this.cuisine = const [],
    this.menu = const [],
    this.phone,
    this.verified = false,
  });

  final String id;
  final String name;
  final String? address;
  final String? destination;
  final String? openingHours;
  final List<String> cuisine;
  final List<MenuItem> menu;
  final String? phone;
  final bool verified;
}

class RestaurantSlot {
  const RestaurantSlot({required this.startsAt, required this.available});

  final DateTime startsAt;
  final bool available;
}

class RestaurantRequest {
  const RestaurantRequest({
    required this.id,
    required this.businessName,
    required this.startAt,
    required this.adults,
    required this.children,
    required this.state,
    this.notes,
    this.decisionReason,
    this.version = 0,
    this.tripId,
  });

  final int version;
  final String? tripId;
  final String id;
  final String businessName;
  final DateTime startAt;
  final int adults;
  final int children;
  final String state;
  final String? notes;
  final String? decisionReason;

  bool get canCancel => state == 'REQUESTED' || state == 'CONFIRMED';
}

// ---------------------------------------------------------------- Guides

class GuidePromotion {
  const GuidePromotion({
    required this.id,
    required this.revisionId,
    required this.title,
    required this.areaId,
    required this.topicIds,
    this.summary,
    this.priceAmount,
    this.priceUnit,
    this.canRequest = true,
  });

  final String id;
  final String revisionId;
  final String title;
  final String? summary;
  final String areaId;
  final List<String> topicIds;
  final num? priceAmount;
  final String? priceUnit;
  final bool canRequest;
}

class TaxonomyItem {
  const TaxonomyItem({
    required this.id,
    required this.labelVi,
    required this.labelEn,
  });

  final String id;
  final String labelVi;
  final String labelEn;

  String label(bool vietnamese) => vietnamese ? labelVi : labelEn;
}

class GuideTaxonomy {
  const GuideTaxonomy({
    this.areas = const [],
    this.topics = const [],
    this.languages = const [],
  });

  final List<TaxonomyItem> areas;
  final List<TaxonomyItem> topics;
  final List<TaxonomyItem> languages;
}

class GuideFilter {
  const GuideFilter({this.areaId, this.topicId, this.language});

  final String? areaId;
  final String? topicId;
  final String? language;

  @override
  bool operator ==(Object other) =>
      other is GuideFilter &&
      other.areaId == areaId &&
      other.topicId == topicId &&
      other.language == language;

  @override
  int get hashCode => Object.hash(areaId, topicId, language);
}

class GuideProfile {
  const GuideProfile({
    required this.businessId,
    required this.name,
    this.bio,
    this.languages = const [],
    this.yearsExperience,
    this.priceAmount,
    this.priceUnit,
    this.promotions = const [],
  });

  final String businessId;
  final String name;
  final String? bio;
  final List<String> languages;
  final int? yearsExperience;
  final num? priceAmount;
  final String? priceUnit;
  final List<GuidePromotion> promotions;
}

class GuideInquiryDraft {
  const GuideInquiryDraft({
    required this.promotion,
    required this.dateFrom,
    required this.dateTo,
    required this.adults,
    required this.children,
    required this.durationMinutes,
    required this.goals,
    this.supportNotes,
    this.minBudgetVnd,
    this.maxBudgetVnd,
  });

  final GuidePromotion promotion;
  final DateTime dateFrom;
  final DateTime dateTo;
  final int adults;
  final int children;
  final int durationMinutes;
  final String goals;
  final String? supportNotes;
  final int? minBudgetVnd;
  final int? maxBudgetVnd;
}

class GuideInquiry {
  const GuideInquiry({
    required this.id,
    required this.guideBusinessId,
    required this.state,
    required this.createdAt,
    this.goals,
    this.dateFrom,
    this.dateTo,
    this.entries = const [],
    this.version = 0,
  });

  final int version;

  final String id;
  final String guideBusinessId;
  final String state;
  final DateTime createdAt;
  final String? goals;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final List<String> entries;

  bool get canWithdraw =>
      state != 'WITHDRAWN' && state != 'DECLINED' && state != 'EXPIRED';
}

// --------------------------------------------------------------- Rentals

class RentalItem {
  const RentalItem({
    required this.id,
    required this.businessId,
    required this.name,
    required this.pricePerDay,
    this.category,
    this.description,
    this.thumbnailUrl,
    this.depositAmount,
    this.deliveryAvailable = false,
    this.deliveryFee,
    this.storePickupAvailable = true,
  });

  final num? deliveryFee;

  /// False when the shop only delivers (pickup option DOOR_DELIVERY).
  final bool storePickupAvailable;
  final String id;
  final String businessId;
  final String name;
  final num pricePerDay;
  final String? category;
  final String? description;
  final String? thumbnailUrl;
  final num? depositAmount;
  final bool deliveryAvailable;
}

class RentalDraft {
  const RentalDraft({
    required this.item,
    required this.pickupAt,
    required this.returnAt,
    required this.quantity,
    required this.customerName,
    required this.customerPhone,
    this.note,
    this.deliveryAddress,
  });

  /// Set for door delivery; null means pickup at the store.
  final String? deliveryAddress;
  final RentalItem item;
  final DateTime pickupAt;
  final DateTime returnAt;
  final int quantity;
  final String customerName;
  final String customerPhone;
  final String? note;
}

class RentalBooking {
  const RentalBooking({
    required this.id,
    required this.code,
    required this.itemName,
    required this.pickupAt,
    required this.returnAt,
    required this.quantity,
    required this.total,
    required this.status,
    this.tripId,
  });

  final String id;
  final String code;
  final String itemName;
  final DateTime pickupAt;
  final DateTime returnAt;
  final int quantity;
  final num total;
  final String status;
  final String? tripId;

  bool get canCancel => status == 'PENDING' || status == 'CONFIRMED';
}

// --------------------------------------------------------------- Support

class SupportCase {
  const SupportCase({
    required this.id,
    required this.resourceType,
    required this.category,
    required this.state,
    required this.createdAt,
    this.reason,
    this.resolutionNote,
  });

  final String id;
  final String resourceType;
  final String category;
  final String state;
  final DateTime createdAt;
  final String? reason;
  final String? resolutionNote;
}

/// All methods throw `AppFailure` (never raw Dio errors).
abstract interface class ReservationsRepository {
  // Hotels
  Future<List<HotelOffer>> searchHotels(HotelSearch search);

  Future<HotelBooking> holdRoom(
    HotelOffer offer,
    HotelSearch search,
    String idempotencyKey,
  );

  Future<List<HotelBooking>> hotelBookings();

  Future<HotelBooking> hotelBooking(String id);

  Future<void> cancelHotelBooking(HotelBooking booking);

  Future<List<HotelVoucher>> availableVouchers();

  Future<void> applyVoucher(String bookingId, String code);

  Future<void> removeVoucher(String bookingId);

  // Restaurants
  Future<List<RestaurantListing>> restaurants({String? query});

  Future<RestaurantListing> restaurant(String id);

  Future<List<RestaurantSlot>> restaurantSlots(
    String id,
    DateTime date,
    int partySize,
  );

  Future<RestaurantRequest> requestTable({
    required String businessId,
    required DateTime startAt,
    required int adults,
    required int children,
    String? notes,
    required String idempotencyKey,
  });

  Future<List<RestaurantRequest>> myRestaurantRequests();

  Future<void> cancelRestaurantRequest(RestaurantRequest request);

  // Guides
  Future<List<GuideProfile>> guides({GuideFilter filter = const GuideFilter()});

  Future<GuideTaxonomy> guideTaxonomy();

  Future<GuideProfile> guide(String id);

  Future<GuideInquiry> createInquiry(
    String guideBusinessId,
    GuideInquiryDraft draft,
  );

  Future<List<GuideInquiry>> myInquiries();

  Future<GuideInquiry> inquiry(String id);

  Future<void> withdrawInquiry(GuideInquiry inquiry);

  // Rentals
  Future<List<RentalItem>> rentalItems({String? query});

  Future<RentalBooking> bookRental(RentalDraft draft);

  Future<List<RentalBooking>> myRentals();

  Future<void> cancelRental(String id);

  // Support
  Future<List<SupportCase>> supportCases();

  Future<SupportCase> createSupportCase({
    required String resourceType,
    required String resourceId,
    required String category,
    required String reason,
  });
}
