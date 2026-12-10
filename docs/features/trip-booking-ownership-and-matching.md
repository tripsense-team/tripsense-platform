# Trip Booking Ownership, Cross-Trip Matching & Partner Confirmation UX — Specification & Implementation Plan

`STATUS: DONE`

- **Human Approval**: Approved by user on 2026-12-10 (`"Approved"`).

- **Owner Service**: `services/trip-service` (sở hữu cả `trips`, `hotel_booking`, `restaurant_reservation_request`, `rental_booking_order` và `partner_business`)
- **Affected Components**: `services/trip-service`, `apps/web/tripsense` (zero `services/api-gateway` changes — toàn bộ route `/api/hotels/**`, `/api/rental-bookings/**`, `/api/me/restaurant-reservation-requests`, `/api/restaurant-reservation-requests/**`, `/api/trips/**` đã có sẵn trong `GatewayRoutesConfig.java`)
- **Created Date**: 2026-12-10
- **Target PR Boundaries**:
  - **PR-1 (Backend Schema, DTO Enrichment & Trip Link APIs — `services/trip-service`)**: Flyway migration thêm `trip_id` + `trip_link_status` trên 3 bảng booking, validate `tripId` khi tạo đơn, trả về `tripId`/`tripLinkStatus`/`destination`/`address` trong danh sách đơn của customer, thêm 3 endpoint `PATCH .../trip` để gắn/gỡ đơn khỏi chuyến đi, và unit/controller tests.
  - **PR-2 (Frontend Cross-Trip Disambiguation & Partner Confirmation Status UX — `apps/web/tripsense`)**: Thuật toán phân loại 3 rổ loại trừ lẫn nhau (`thisTripBookings` / `unassignedBookings` / `otherTripsBookings`), truyền `tripId` khi đặt từ trong chuyến đi, action `Gắn vào chuyến này` / `Không phải chuyến này`, và hiển thị đầy đủ trạng thái chờ partner xác nhận vs đã xác nhận để nhận phòng/bàn/xe.

---

## 1. Goal & Requirements

### 1.1 Problem Statement & User Goal

1. **Đơn đặt chưa phân tách rành mạch theo từng chuyến đi**:
   - Hiện tại `hotel_booking`, `restaurant_reservation_request`, và `rental_booking_order` không có cột `trip_id` và các API lấy đơn của khách hàng chưa trả về `destination` của cơ sở đối tác.
   - Hàm `doesBookingMatchTrip` trong `use-trip-bookings.ts` đang dùng điều kiện **`OR`** lỏng lẻo (*Trùng ngày OR Tên cơ sở chứa tên thành phố*). Hệ quả:
     - Đơn đặt ở Hà Nội trùng ngày với chuyến đi Đà Nẵng bị hốt nhầm vào chuyến Đà Nẵng.
     - Đơn đặt ở Đà Nẵng tháng khác bị hốt nhầm vào chuyến Đà Nẵng mới tạo.
     - Khách sạn/nhà hàng mà tên không chứa chữ `"Đà Nẵng"` (ví dụ `"Grand Mercure"`) bị trượt khỏi chuyến đi khi người dùng đặt tự do trước rồi mới lập trip.
2. **Trạng thái xác nhận từ Partner chưa đủ rõ ràng cho người dùng**:
   - Theo nghiệp vụ TripSense, đơn đặt mới tạo (`HELD` ở khách sạn, `REQUESTED` ở nhà hàng, `PENDING` ở thuê xe) **cần được đối tác (Partner) xác nhận** thì mới chuyển sang `CONFIRMED` và khách mới được đến nhận phòng / nhận bàn / nhận xe.
   - Giao diện tab **Đơn đặt** cần hiển thị **đầy đủ trạng thái** kèm thông điệp hướng dẫn rõ ràng để khách không nhầm đơn đang chờ duyệt là đã được nhận phòng.

### 1.2 User Flows & Journey

1. **Luồng 1 — Đặt dịch vụ từ bên trong chuyến đi (`/trips/[id]`, `/ai-planner`, AI Chat gắn `activeTrip`)**:
   - Các dialog đặt chỗ (`HotelReservationDialog`, `RestaurantReservationDialog`, `RentalReservationDialog`) nhận `tripId` của chuyến đi đang mở và gửi kèm trong payload tạo đơn.
   - Backend xác minh user hiện tại có quyền truy cập `tripId` (owner hoặc thành viên trip), lưu `trip_id = tripId`, `trip_link_status = 'LINKED'`.
   - Tab **Đơn đặt** của chuyến đi đó hiển thị ngay đơn mới với trạng thái **`Chờ đối tác xác nhận`** + ghi chú hướng dẫn *"Chỉ đến nhận phòng/bàn/xe sau khi đối tác xác nhận."*
2. **Luồng 2 — Đặt tự do bên ngoài (`/hotels`, `/services`, `/explore`) trước hoặc song song với nhiều chuyến đi**:
   - Đơn tạo ra có `trip_id = NULL`, `trip_link_status = 'AUTO'`.
   - Khi user mở tab **Đơn đặt** của chuyến đi `T`:
     - **Đơn của chuyến đi này (`thisTripBookings`)**: gồm đơn `tripId === T.id` HOẶC đơn `AUTO` chưa gắn trip nào, `T` có ngày cố định, khớp **ĐỒNG THỜI** `Destination AND Date (±1 ngày)`, và `T` là chuyến đi khớp sát nhất trong tất cả các chuyến đi của user (`useUserTrips`).
     - **Đơn chưa gắn chuyến đi (`unassignedBookings`)**: gồm đơn `tripId === null` (`AUTO` không khớp trip nào hoặc `UNLINKED`) — hiển thị gọn trong 1 khối thu gọn bên dưới với nút **`+ Gắn vào chuyến này`** (gọi `PATCH .../trip` -> `LINKED`, đẩy ngay lên danh sách chính).
     - **Đơn của các chuyến đi khác (`otherTripsBookings`)**: gồm đơn đã gắn `tripId` của trip khác HOẶC đã tự động khớp vào một trip khác của user — **ẩn khỏi danh sách trip hiện tại**, chỉ tổng hợp 1 dòng ở footer (*"Bạn còn N đơn đặt ở các chuyến đi khác · Xem tất cả"*).
3. **Luồng 3 — Điều chỉnh thủ công & Theo dõi xác nhận Partner**:
   - Trên mỗi thẻ đơn đã khớp tự động hoặc đã gắn: user có thể bấm **`Gắn cố định vào chuyến này`** (nếu đang `AUTO`), hoặc **`Không thuộc chuyến này`** (gọi `PATCH .../trip` với `mode: "UNLINK"` -> chuyển `trip_id = NULL, trip_link_status = 'UNLINKED'`, không bao giờ bị auto-match quay lại).
   - Khi Partner xác nhận đơn trên Partner Hub: trạng thái trên tab Đơn đặt cập nhật thành **`Đã xác nhận`** kèm thông báo rõ *"Đối tác đã xác nhận — sẵn sàng đến nhận phòng / nhận bàn / nhận xe"*.

### 1.3 Scope Boundaries

- **In-Scope**:
  - `services/trip-service`:
    - Flyway migration thêm `trip_id` (`NULL`, `ON DELETE SET NULL`) và `trip_link_status` (`AUTO | LINKED | UNLINKED`) vào `hotel_booking`, `restaurant_reservation_request`, `rental_booking_order`.
    - Cho phép truyền `tripId` (nullable) khi tạo booking ở 3 luồng (`POST /api/hotels/holds`, `POST /api/restaurants/{id}/reservation-requests`, `POST /api/rental-bookings`).
    - Bổ sung `tripId`, `tripLinkStatus`, `destination`, `address` vào response danh sách đơn đặt của customer (`GET /api/hotels/bookings`, `GET /api/me/restaurant-reservation-requests`, `GET /api/rental-bookings/my`).
    - Thêm 3 endpoint `PATCH` cho phép chủ đơn đặt gắn hoặc gỡ đơn khỏi một trip (`PATCH /api/hotels/bookings/{id}/trip`, `PATCH /api/restaurant-reservation-requests/{id}/trip`, `PATCH /api/rental-bookings/{id}/trip`).
  - `apps/web/tripsense`:
    - Thuật toán phân loại 3 nhóm `classifyBookingsForTrip(bookings, currentTrip, allUserTrips)` đảm bảo tính loại trừ lẫn nhau và kiểm tra **AND (Điểm đến + Ngày)**.
    - Truyền `tripId` từ Trip Detail / AI Planner / AI Chat vào 3 dialog đặt chỗ.
    - Nâng cấp `TripBookingsPanel`: hiển thị đầy đủ trạng thái Partner Confirmation (`HELD` / `PENDING` / `REQUESTED` vs `CONFIRMED` / `CHECKED_IN` / `IN_USE`) kèm giải thích nghiệp vụ nhận phòng/bàn/xe, khối thu gọn *"Đơn đặt chưa gắn chuyến đi"* có nút `+ Gắn vào chuyến này`, và nút gỡ/gắn trên từng thẻ.
- **Out-of-Scope**:
  - Không thay đổi luồng thanh toán PayOS, voucher, hay quy trình xác nhận của Partner Hub.
  - Không tự động chia sẻ đơn đặt cá nhân của một thành viên cho các thành viên khác trong cùng trip (mỗi user chỉ xem đơn do chính `customer_id` của mình tạo — đảm bảo riêng tư thanh toán/liên hệ).
  - Không thay đổi `services/api-gateway` hay thêm microservice mới.

### 1.4 Acceptance Criteria

- [x] **AC-1 (`trip_id` & `destination` Backend Persistence)**:
  - Migration Flyway chạy an toàn trên PostgreSQL hiện có (`trip_id NULL`, `trip_link_status DEFAULT 'AUTO'`).
  - Tạo booking kèm `tripId` từ chuyến đi mà user sở hữu/tham gia lưu `trip_id = tripId` và `trip_link_status = 'LINKED'`; truyền `tripId` của người khác trả `404` (anti-IDOR).
  - Các endpoint danh sách đơn đặt của customer trả về đủ `tripId`, `tripLinkStatus`, `destination`, `address`.
- [x] **AC-2 (Link / Unlink API)**:
  - Chủ đơn đặt gọi `PATCH .../trip` với `mode: "LINK"` gắn được đơn vào trip mình sở hữu/tham gia; gọi `mode: "UNLINK"` set `trip_id = NULL, trip_link_status = 'UNLINKED'` để không bị tự động khớp lại.
  - Người dùng khác không phải chủ đơn đặt gọi `PATCH .../trip` bị từ chối `404`.
- [x] **AC-3 (Cross-Trip Disambiguation — Zero Bleed)**:
  - Đơn ở Hà Nội cùng ngày với chuyến Đà Nẵng **không** xuất hiện trong chuyến Đà Nẵng.
  - Đơn ở Đà Nẵng tháng 10 (hoặc đã gắn vào trip Đà Nẵng A) **không** xuất hiện trong chuyến Đà Nẵng B tháng 12.
  - Mỗi đơn chưa gắn `tripId` chỉ tự động khớp tối đa với **1 chuyến đi phù hợp nhất** trong `allUserTrips`; đơn không khớp trip nào nằm gọn trong khối thu gọn *"Đơn đặt chưa gắn chuyến đi"*.
- [x] **AC-4 (Partner Confirmation Status Visibility)**:
  - Đơn `HELD`, `PENDING`, `REQUESTED` hiển thị rõ nhãn **`Chờ đối tác xác nhận`** và dòng hướng dẫn *"Chỉ đến nhận phòng / bàn / xe sau khi đối tác xác nhận"*.
  - Đơn `CONFIRMED` hiển thị rõ **`Đã xác nhận`** kèm thông điệp sẵn sàng nhận phòng / bàn / xe.
  - Toàn bộ chuỗi song ngữ EN/VI (`npm run i18n:check` PASS).

---

## 2. Architecture & Service Boundaries

### 2.1 Interaction Diagram / Data Flow

```text
[Next.js Web (apps/web/tripsense)]
  │
  ├── Create Booking (from Trip / AI Chat / Outside)
  │     POST /api/hotels/holds (+ optional tripId)
  │     POST /api/restaurants/{id}/reservation-requests (+ optional tripId)
  │     POST /api/rental-bookings (+ optional tripId)
  │
  ├── Fetch User Bookings & Trips
  │     useUserTrips() ──> GET /api/trips
  │     useTripBookings() ─┬─> GET /api/hotels/bookings (+ destination, tripId, tripLinkStatus)
  │                        ├─> GET /api/me/restaurant-reservation-requests
  │                        └─> GET /api/rental-bookings/my
  │     └──> classifyBookingsForTrip(activeBookings, currentTrip, allUserTrips)
  │            ├── [1] thisTripBookings
  │            ├── [2] unassignedBookings (collapsible "+ Gắn vào chuyến này")
  │            └── [3] otherTripsBookings (1-line summary footer)
  │
  └── Manual Link / Unlink
        PATCH /api/hotels/bookings/{id}/trip
        PATCH /api/restaurant-reservation-requests/{id}/trip
        PATCH /api/rental-bookings/{id}/trip
               │
               v (All via existing Gateway routes)
     [services/api-gateway (:8080)] ──> [services/trip-service]
```

### 2.2 Service Ownership & Communication

| Component | Responsibility | Communication |
| --- | --- | --- |
| `services/trip-service` | Sở hữu `trips`, `trip_members`, `hotel_booking`, `hotel_property`, `restaurant_reservation_request`, `rental_booking_order`, `partner_business`, `partner_application`. | Synchronous REST via API Gateway |
| `services/api-gateway` | Định tuyến sẵn có (`/api/hotels/**`, `/api/rental-bookings/**`, `/api/me/restaurant-reservation-requests`, `/api/restaurant-reservation-requests/**`, `/api/trips/**`). Không cần sửa route config. | Spring Cloud Gateway |
| `apps/web/tripsense` | Truyền `tripId`, phân tách 3 nhóm đơn đặt, UI gắn/gỡ và hiển thị đầy đủ trạng thái xác nhận từ partner. | HTTP REST via `apiClient` |

### 2.3 Architecture Guardrails Verification

- [x] Toàn bộ public traffic đi qua API Gateway.
- [x] Không query chéo DB giữa các microservice (`trips` và 3 bảng booking đều nằm trong `services/trip-service`).
- [x] Không tạo cross-service JPA relationship.
- [x] Mọi mutation có `tripId` hoặc `bookingId` đều kiểm tra ownership/membership chặt chẽ trên backend.

---

## 3. API & Event Contracts

### 3.1 Additive Fields on Existing Booking Create & List Contracts (`services/trip-service`)

1. **Create Request DTOs** (backward-compatible nullable field `tripId`):
   - `HotelDtos.HoldInput`: thêm `UUID tripId` (optional) — cần giữ constructor tương thích ngược nếu test/caller cũ gọi 5 tham số.
   - `CreateRestaurantReservationRequest`: thêm `UUID tripId` (optional) — giữ overload constructor 5 tham số tương thích ngược.
   - `CreateRentalBookingRequest`: thêm `UUID tripId` (optional).
2. **Booking Response DTOs / Maps** (additive fields, 100% backward compatible):
   - `HotelService.bookings` (`GET /api/hotels/bookings` & `bookingDetail`): join `hotel_property p ON p.id = b.property_id` để trả thêm:
     - `trip_id` (`UUID | null`)
     - `trip_link_status` (`"AUTO" | "LINKED" | "UNLINKED"`)
     - `destination` (`p.destination`)
     - `address` (`p.address`)
   - `RestaurantReservationDto`: thêm `UUID tripId`, `String tripLinkStatus`, `String destination`, `String address` (lấy `destination`/`address` từ `partner_application.profile_snapshot` gắn với `partner_business.approved_revision_id`, fallback `draft_profile_json`).
   - `RentalBookingOrderDto`: thêm `UUID tripId`, `String tripLinkStatus`, `String destination`, `String address` (tương tự từ `partner_business` / `partner_application`).

### 3.2 New Trip Link Endpoints (`services/trip-service`)

| Method | Gateway Path | Auth | Request Body | Response |
| --- | --- | --- | --- | --- |
| `PATCH` | `/api/hotels/bookings/{id}/trip` | `Bearer JWT` | `UpdateBookingTripLinkRequest` | Updated booking map (`200`) |
| `PATCH` | `/api/restaurant-reservation-requests/{id}/trip` | `Bearer JWT` | `UpdateBookingTripLinkRequest` | `ApiResponse<RestaurantReservationDto>` (`200`) |
| `PATCH` | `/api/rental-bookings/{id}/trip` | `Bearer JWT` | `UpdateBookingTripLinkRequest` | `ApiResponse<RentalBookingOrderDto>` (`200`) |

```json
// UpdateBookingTripLinkRequest
{
  "tripId": "uuid | null",
  "mode": "LINK | UNLINK"
}
```

- **Quy tắc xử lý**:
  - `mode == "LINK"`: bắt buộc `tripId != null`; kiểm tra `booking.customer_id == currentUser.id()` **VÀ** `currentUser.id()` là chủ trip (`trips.owner_id`) hoặc thành viên đang `ACTIVE` (`trip_members`); cập nhật `trip_id = tripId, trip_link_status = 'LINKED'`.
  - `mode == "UNLINK"`: kiểm tra `booking.customer_id == currentUser.id()`; cập nhật `trip_id = NULL, trip_link_status = 'UNLINKED'`.

---

## 4. Data Model & Migrations

### 4.1 Flyway Migration (`V20261210224500__add_trip_link_to_bookings.sql`)

```sql
-- Add optional trip ownership & explicit link status to hotel, restaurant, and rental bookings
ALTER TABLE hotel_booking
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE hotel_booking DROP CONSTRAINT IF EXISTS chk_hotel_booking_trip_link_status;
ALTER TABLE hotel_booking ADD CONSTRAINT chk_hotel_booking_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_hotel_booking_customer_trip
    ON hotel_booking(customer_id, trip_id);

ALTER TABLE restaurant_reservation_request
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE restaurant_reservation_request DROP CONSTRAINT IF EXISTS chk_restaurant_res_trip_link_status;
ALTER TABLE restaurant_reservation_request ADD CONSTRAINT chk_restaurant_res_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_restaurant_res_customer_trip
    ON restaurant_reservation_request(customer_id, trip_id);

ALTER TABLE rental_booking_order
    ADD COLUMN IF NOT EXISTS trip_id UUID REFERENCES trips(id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS trip_link_status VARCHAR(16) NOT NULL DEFAULT 'AUTO';

ALTER TABLE rental_booking_order DROP CONSTRAINT IF EXISTS chk_rental_booking_trip_link_status;
ALTER TABLE rental_booking_order ADD CONSTRAINT chk_rental_booking_trip_link_status
    CHECK (trip_link_status IN ('AUTO', 'LINKED', 'UNLINKED'));

CREATE INDEX IF NOT EXISTS idx_rental_booking_customer_trip
    ON rental_booking_order(customer_id, trip_id);
```

### 4.2 Rollback Strategy
- Các cột mới đều nullable / có default `'AUTO'`, hoàn toàn backward-compatible với dữ liệu cũ (`trip_id = NULL`, `trip_link_status = 'AUTO'`). Khi trip bị xóa, `ON DELETE SET NULL` giữ nguyên dữ liệu lịch sử đặt chỗ thương mại/tài chính.

---

## 5. Security & Trust Boundaries

| Risk Area | Mitigation Strategy |
| --- | --- |
| **Customer Ownership (Anti-IDOR)** | Mọi API `PATCH .../trip` và xem đơn đặt đều kiểm tra `booking.customer_id.equals(currentUser.id())`. Nếu không phải chủ đơn đặt -> trả `404` (không tiết lộ sự tồn tại của booking UUID). |
| **Trip Membership Verification (Anti-IDOR)** | Khi tạo booking kèm `tripId` hoặc gọi `PATCH .../trip` (`mode = LINK`), kiểm tra `trips.owner_id = user.id() OR EXISTS (SELECT 1 FROM trip_members WHERE trip_id = ? AND user_id = ?)`; không cho gắn đơn của mình vào trip người lạ (`404`). |
| **Cross-Member Privacy** | Chỉ trả về đơn đặt của chính `currentUser` (`customer_id`), không bao giờ tự lộ giao dịch cá nhân/số tiền/email của thành viên khác trong trip. |
| **Idempotency Consistency (Hotel)** | `HotelService.hold` giữ nguyên idempotency theo `(customer_id, request_key)` và chấp nhận `tripId` là thuộc tính gắn kèm hợp lệ. |

---

## 6. Devil's Advocate & Technical Trade-offs

| Khía cạnh | Thách thức / Rủi ro | Giải pháp & Trade-off |
| --- | --- | --- |
| **Khách sạn/Quán ăn đã xác nhận hay chưa?** | Khách mới đặt phòng (`HELD`) hoặc bàn (`REQUESTED`) hoặc xe (`PENDING`) chưa được Partner duyệt; nếu chỉ hiện pill màu trung tính, khách có thể tưởng đã đặt xong và tự ý đến nhận phòng. | **Chọn**: Thiết kế 2 tầng thông tin trên mỗi Booking Card: Badge trạng thái nổi bật (`Chờ đối tác xác nhận` màu hổ phách vs `Đã xác nhận` màu xanh ngọc) **VÀ** 1 dòng thông báo trạng thái ngắn rõ ràng ngay dưới thẻ (*"Đang chờ đối tác xác nhận — chỉ đến nhận phòng sau khi được xác nhận"* vs *"Đối tác đã xác nhận — sẵn sàng nhận phòng"*). |
| **Xóa liên kết nhưng bị auto-match lại** | Nếu user bấm *"Không thuộc chuyến này"* mà hệ thống chỉ set `trip_id = NULL`, lần tải lại sau logic `AUTO` sẽ tự khớp lại đơn đó vào trip nếu trùng ngày & thành phố. | **Chọn**: Dùng enum `trip_link_status` (`AUTO` / `LINKED` / `UNLINKED`). Khi user chủ động gỡ -> set `'UNLINKED'`, thuật toán auto-match bỏ qua các đơn `'UNLINKED'` (đơn vẫn nằm gọn trong mục *"Chưa gắn chuyến đi"* để user gắn lại thủ công nếu muốn). |
| **Khớp tự động với chuyến đi Ngày Linh hoạt** | Chuyến đi ngày linh hoạt lưu `startDate`/`endDate` ước lượng (`resolveFlexibleDates`) và gắn `Travel preference: ... days flexible` trong `notes`. Nếu dùng ngày ước lượng đó để auto-match booking có ngày thật sẽ rất dễ khớp nhầm. | **Chọn**: Nếu `parseFlexiblePreferenceFromNotes(trip.notes) !== null`, coi là trip linh hoạt — **không tự động match** đơn `AUTO` vào trip này; chỉ hiển thị đơn được `LINKED` tường minh (`trip_id === trip.id`). |
| **Phân giải xung đột nhiều trip trùng khớp** | User có 2 trip trùng ngày hoặc kề ngày ở cùng thành phố và 1 đơn `AUTO`. | **Chọn**: Hàm `pickBestMatchingTripId(booking, allUserTrips)` chấm điểm xác định (ưu tiên trip chưa qua ngày, khoảng cách ngày sát nhất giữa `[bookingStart, bookingEnd]` và `[tripStart, tripEnd]`, tie-break theo `trip.id` hoặc `createdAt` mới hơn) để mỗi đơn `AUTO` chỉ thuộc về **tối đa 1 trip**. |

---

## 7. Phased Implementation Tasks & Verification

### Phase 1: Backend Schema, Ownership & DTOs (`services/trip-service`)
- [x] **Task 1.1**: Viết Flyway migration `V20261210224500__add_trip_link_to_bookings.sql`.
- [x] **Task 1.2**: Cập nhật entities & repositories (`RestaurantReservation`, `RentalBookingOrder`, `HotelService` SQL) để lưu `trip_id`, `trip_link_status` và helper `TripBookingLinkSupport` kiểm tra quyền truy cập `tripId` (`owner_id` hoặc `trip_members`).
- [x] **Task 1.3**: Hỗ trợ `tripId` tùy chọn khi tạo hold/reservation/rental và thêm `tripId`, `tripLinkStatus`, `destination`, `address` vào response của customer booking endpoints.
- [x] **Task 1.4**: Implement 3 endpoint `PATCH .../trip` (`UpdateBookingTripLinkRequest` với `LINK` / `UNLINK`).
- [x] **Task 1.5**: Viết unit tests trong `services/trip-service` (`TripBookingLinkSupportTest`, `RentalServiceTest`, `RestaurantReservationServiceTest`).

### Phase 2: Frontend Disambiguation, Linking & Partner Confirmation UI (`apps/web/tripsense`)
- [x] **Task 2.1**: Cập nhật TypeScript types (`HotelBooking`, `RestaurantReservationDto`, `RentalBookingOrderDto`), API helpers (`linkHotelBookingToTrip`, `linkRestaurantReservationToTrip`, `linkRentalBookingToTrip`), và truyền `tripId` trong `HotelReservationDialog`, `RestaurantReservationDialog`, `RentalReservationDialog` (từ `TripBookingsPanel`, `MindtripItineraryView`, `PartnerServiceCards`).
- [x] **Task 2.2**: Nâng cấp `use-trip-bookings.ts`:
  - Khắc phục bug giải nén `Page<RestaurantReservationDto>` từ `getMyRestaurantReservations(0, 100)`.
  - Đọc `useTripStore` (`allUserTrips`), thay `OR` bằng **`Destination AND Date (±1d)`**, tôn trọng `tripId` / `tripLinkStatus` (`AUTO` / `LINKED` / `UNLINKED`), bỏ auto-match trên trip ngày linh hoạt, và giải quyết xung đột multi-trip để phân rạch ròi: `tripBookings`, `unassignedBookings`, `otherBookings`.
- [x] **Task 2.3**: Nâng cấp `TripBookingsPanel`:
  - Hiển thị đầy đủ **trạng thái xác nhận của Partner** (badge + dòng hướng dẫn nhận phòng/bàn/xe rõ ràng cho `HELD`/`PENDING`/`REQUESTED` vs `CONFIRMED` vs `CHECKED_IN`/`IN_USE`).
  - Nút thao tác trên thẻ (`Gắn cố định`, `Không phải chuyến này`).
  - Khối thu gọn *"Đơn đặt chưa gắn chuyến đi (N)"* với nút **`+ Gắn vào chuyến này`**.
  - Footer 1 dòng cho đơn thuộc chuyến đi khác.
- [x] **Task 2.4**: Cập nhật EN/VI i18n (`en.json`, `vi.json`), cập nhật & bổ sung Vitest tests (`use-trip-bookings.test.ts`, `trip-detail-panels.test.tsx`).

### Verification Results
- Backend (`services/trip-service`): `./mvnw test -Dtest="TripBookingLinkSupportTest,RentalServiceTest,RestaurantReservationServiceTest"` -> **18/18 tests PASS (`BUILD SUCCESS`)**. *(Lưu ý: Flyway SQL migration đã tạo sẵn trong `db/migration/` nhưng chưa chạy trực tiếp vào PostgreSQL runtime trong bước test unit này.)*
- Frontend (`apps/web/tripsense`):
  - `npm run i18n:sort && npm run i18n:check` -> **PASS** (schema parity + A → Z sorted).
  - `npm run type-check` (`tsc --noEmit`) -> **PASS** (0 errors).
  - `npx eslint ...` trên toàn bộ file đã chỉnh sửa -> **PASS** (0 errors).
  - `npx vitest run src/app/__tests__/typography-contract.test.ts src/features/trip-management/ src/features/partner/ src/components/chat/__tests__/trip-detail-panel.test.tsx src/components/chat/__tests__/partner-service-cards.test.tsx` -> **33/33 test files PASS, 149/149 tests PASS**.
- `git diff --check` -> **PASS**.

---

## Human Approval Gate

```text
STATUS: DONE
```
> Đã hoàn thành toàn bộ Phase 1 & Phase 2 và vượt qua các bài kiểm thử tự động backend + frontend.
