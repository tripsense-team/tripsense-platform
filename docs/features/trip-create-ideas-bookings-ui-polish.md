# Trip Create Form, Ideas Place Picker, Active-Only Bookings UI & Itinerary Count Fix — Specification & Implementation Plan

`STATUS: DONE`

- **Human Approval**: Approved by user on 2026-12-10 (`"Tiến hành implements"`).
- **Completed Date**: 2026-12-10

- **Owner Component**: `apps/web/tripsense` (pure Frontend UI/UX overhaul & bugfix reusing existing `trip-service` and `place-service` REST APIs via API Gateway)
- **Affected Components**: `apps/web/tripsense` (zero backend schema/migration, zero `services/trip-service`, zero `services/api-gateway` changes)
- **Created Date**: 2026-12-10
- **Target PR Boundaries**:
  - **PR-1 (Bugfix & Form Overhaul)**: Fix `{{count}}` interpolation in `MindtripItineraryView` + redesign `CreateTripDialog` (`/trips`) with working Flexible Dates mode, dynamic day/night pill, smart touched-state validation, destination autocomplete, traveler stepper, and formatted VND budget input.
  - **PR-2 (Ideas Place Picker & Subtle Active-Only Bookings UI)**: Add `AddIdeaPlaceDialog` (`addPlaceToTrip`) + replace primary AI CTA in `TripIdeasPanel`, filter expired/past-date bookings in `useTripBookings`, localize booking status labels, and replace aggressive default partner checklists in `TripBookingsPanel` with a clean empty state + collapsed-by-default optional suggestions toggle.

---

## 1. Goal & Requirements

### 1.1 Problem Statement & User Goal

Kiểm tra thực tế trên luồng **Quản lý Chuyến đi (`/trips`, `/trips/[tripId]`, và ngăn kéo `/ai-planner`)** cho thấy 4 lỗi UX/UI và hiển thị cần xử lý trước:

1. **Tab Lịch trình (`MindtripItineraryView`) hiển thị sai chuỗi i18n**:
   - Dòng `1147` gọi `{daysCount} {t("trip.daysCount")}` mà thiếu tham số `{ count: daysCount }`, khiến giao diện in literal **`2 {{count}} ngày`**.
2. **Form Tạo chuyến đi mới từ `/trips` (`CreateTripDialog`) thô, lỗi tương tác và thiếu đồng bộ**:
   - Nút **`Linh hoạt`** (`trip.flexible`) không có `onClick` handler (bấm không có tác dụng).
   - Pill tóm tắt đáy form hardcode **`3-5 ngày`** (`trip.defaultDurationPill`) bất kể người dùng chọn ngày nào.
   - Hai ô `<input type="date">` bị bóp chật trong `grid-cols-2` lồng bên trong `sm:grid-cols-2` (~100–120px/ô).
   - Validate lỗi đỏ (`missingDestination`) bật sẵn ngay khi vừa mở modal và lặp lại 2 lần (dưới ô Điểm đến và trên nút Tạo).
   - Ảnh bìa cột trái hardcode `tripCoverOptions[0]` không đổi theo điểm đến; nút đóng `X` đặt ở góc trái trên gây lệch bố cục; có icon `<Mic />` giả (`pointer-events-none`); gợi ý điểm đến chỉ hardcode 4 mục nhỏ; ô Số người và Ngân sách thiếu stepper / định dạng tiền tệ `VND`.
3. **Tab Ý tưởng (`TripIdeasPanel`) ép người dùng hỏi AI thay vì chọn địa điểm**:
   - Khi chưa có ý tưởng, CTA chính là **`Hỏi AI gợi ý địa điểm`**; khi đã có ý tưởng, không có nút **`+ Thêm ý tưởng`**.
   - Bấm `+ Thêm địa điểm` trong khối Ý tưởng của `MindtripItineraryView` trên `/trips/[tripId]` chỉ chuyển sang tab Ý tưởng mà không mở trình chọn địa điểm.
4. **Tab Đơn đặt (`TripBookingsPanel` & `useTripBookings`) hiển thị đơn hết hạn và giao diện quá vồ vập**:
   - Các đơn đã **`EXPIRED`**, **`CANCELLED`**, **`REJECTED`**, **`CHECKED_OUT`**, **`RETURNED`**, **`NO_SHOW`** hoặc đã quá ngày sử dụng vẫn hiển thị trong danh sách đơn đặt của chuyến đi mới, với nhãn enum tiếng Anh thô (`EXPIRED`).
   - Khi chuyến đi mới chưa có đơn đặt nào, `TripBookingsPanel` tự động bung ra 3 khối dịch vụ lớn (**Lưu trú — `Chưa đặt`**, **Di chuyển & Thuê xe — `Chưa đặt`**, **Gợi ý đặt bàn trước**) gây cảm giác chào bán vồ vập thay vì tập trung vào đơn đặt thực tế của người dùng.

### 1.2 User Flows & Journey

1. **Tạo chuyến đi mới từ `/trips` (`CreateTripDialog`)**:
   - Người dùng bấm `Tạo chuyến đi` ở `/trips` → mở `CreateTripDialog` sạch sẽ, không hiện sẵn lỗi đỏ.
   - Chọn/nhập **Điểm đến** từ gợi ý `POPULAR_DESTINATIONS` (hoặc nhập tùy ý) → ảnh bìa cột trái và tên chuyến đi mặc định cập nhật theo điểm đến.
   - Chọn chế độ **Thời gian**: chuyển mượt giữa **`Ngày cụ thể`** (2 ô ngày rộng rãi) và **`Linh hoạt`** (chọn số ngày + tháng dự kiến, lưu metadata `[FLEXIBLE_DATES:...]` tương thích 100% với `parseFlexiblePreferenceFromNotes` và `TripPreferencesPanel`).
   - Điều chỉnh **Số người** bằng nút `−` / `+` và **Ngân sách** bằng ô số có nhãn `VND` rõ ràng + chip gợi ý nhanh.
   - Thanh tóm tắt đáy form hiển thị **đúng số ngày/đêm thực tế** (hoặc số ngày linh hoạt), số khách và ngân sách đã định dạng.
2. **Quản lý Ý tưởng (`TripIdeasPanel` & `MindtripItineraryView`)**:
   - Trong tab **Ý tưởng** (cả khi rỗng lẫn khi đã có danh sách) hoặc khi bấm `+ Thêm địa điểm` ở thanh Ý tưởng trên Lịch trình → nút chính **`+ Thêm ý tưởng`** mở **`AddIdeaPlaceDialog`** (tìm kiếm địa điểm qua `searchPlaces`, lọc theo danh mục, hoặc chọn từ `Đã lưu` qua `listSavedPlaces`).
   - Bấm **`+ Lưu ý tưởng`** trên một địa điểm → gọi `addPlaceToTrip(trip.id, place.id)` (`PUT /api/trips/{tripId}/places/{placeRef}`) + `dispatchTripIdeasUpdated(trip.id, place.id)` → địa điểm xuất hiện ngay trong tab **Ý tưởng** và thanh Ý tưởng trên **Lịch trình** (có thể bấm `+ Thêm vào ngày` bất kỳ lúc nào).
3. **Xem Đơn đặt còn hiệu lực trên Tab Đơn đặt (`TripBookingsPanel`)**:
   - `useTripBookings` chỉ giữ các đơn **còn hạn / đang hiệu lực** (`activeBookings`), loại bỏ `EXPIRED`, `CANCELLED`, `REJECTED`, `NO_SHOW`, `CHECKED_OUT`, `RETURNED`, `HELD` đã quá `expires_at`, và các đơn có ngày kết thúc/sử dụng đã qua (`endDate < today`).
   - Toàn bộ badge trạng thái (`CONFIRMED`, `HELD`, `PENDING`, `REQUESTED`, `CHECKED_IN`, `IN_USE`) hiển thị bằng nhãn i18n EN/VI gọn gàng.
   - Khi chuyến đi chưa có đơn đặt còn hiệu lực: hiển thị Empty State thanh lịch kèm nút điều hướng nhẹ (`/hotels`, `/services`), và đặt các gợi ý đối tác (nếu điểm đến có đối tác) vào **1 thanh thu gọn tùy chọn (collapsed-by-default)** không gắn badge cam `"Chưa đặt"` gây áp lực.

### 1.3 Scope Boundaries

- **In-Scope**:
  - Sửa lỗi i18n `{count}` ở `MindtripItineraryView`.
  - Thiết kế lại UI/UX và validation của `CreateTripDialog` (`/trips`) + xử lý `flexible` preference trong `TripManagementView`.
  - Tạo `AddIdeaPlaceDialog` (tái sử dụng `places-api` & `place-actions-api`) và nâng cấp `TripIdeasPanel` + `TripDetailScreen` + `TripDetailPanel` để hành động chính là **`+ Thêm ý tưởng`** chọn địa điểm.
  - Bổ sung bộ lọc **chỉ giữ đơn còn hiệu lực (Active-Only)** trong `useTripBookings`, bản địa hóa badge trạng thái và làm tinh tế UI của `TripBookingsPanel` (gỡ trạng thái ép bung 3 khối `"Chưa đặt"`, thay bằng collapsed-by-default optional toggle).
  - Cập nhật đầy đủ EN/VI i18n (`en.json`, `vi.json`), tuân thủ typography ≥ 11px, semantic tokens, zero-leak error handling, và cập nhật/bổ sung unit tests.
- **Out-of-Scope (Sẽ tách thành Feature Plan riêng ở bước sau theo xác nhận của người dùng)**:
  - Thay đổi logic ghép booking thuộc chuyến đi nào (`doesBookingMatchTrip` cross-trip disambiguation, thêm cột `trip_id` trên `hotel_booking` / `restaurant_reservation_request` / `rental_booking_order`, hoặc bổ sung `destination` vào booking DTOs của `services/trip-service`).
  - Không thay đổi `services/*`, database schema, hoặc `services/api-gateway`.

### 1.4 Acceptance Criteria

- [ ] **AC-1 (`{{count}}` Fix)**: Trên tab Lịch trình (`MindtripItineraryView`), tiêu đề hiển thị đúng số ngày (ví dụ `2 ngày` / `2 days`), không còn literal `{{count}}`.
- [ ] **AC-2 (`CreateTripDialog`)**:
  - Nút `Linh hoạt` hoạt động thật (chuyển đổi giữa Ngày cụ thể và Linh hoạt).
  - Pill thời lượng ở đáy form tính đúng theo ngày bắt đầu–kết thúc hoặc số ngày linh hoạt (không hardcode `3-5 ngày`).
  - Không hiện lỗi đỏ trước khi user tương tác hoặc submit; không trùng lặp thông báo lỗi; không còn icon `<Mic />` chết; ảnh bìa đổi động theo điểm đến; hỗ trợ gợi ý `POPULAR_DESTINATIONS`, stepper số người, và ô ngân sách `VND` dễ đọc.
- [ ] **AC-3 (`TripIdeasPanel` & `AddIdeaPlaceDialog`)**:
  - Tab Ý tưởng (khi rỗng và khi có dữ liệu) hiển thị nút chính **`+ Thêm ý tưởng`** mở dialog tìm/chọn địa điểm và lưu qua `addPlaceToTrip`.
  - `MindtripItineraryView` nút `+ Thêm địa điểm` ở thanh Ý tưởng mở trực tiếp trình thêm ý tưởng trên `/trips/[tripId]`.
- [ ] **AC-4 (`useTripBookings` Active-Only & `TripBookingsPanel` UI)**:
  - Các đơn có trạng thái `EXPIRED`, `CANCELLED`, `REJECTED`, `NO_SHOW`, `CHECKED_OUT`, `RETURNED`, `HELD` hết hạn, hoặc đã quá ngày sử dụng bị loại khỏi danh sách hiển thị mặc định của tab Đơn đặt.
  - Badge trạng thái hiển thị bằng tiếng Việt/Anh chuẩn i18n (không còn chữ `EXPIRED` / `PENDING` thô).
  - Khi chưa có đơn đặt, tab Đơn đặt không tự bung 3 danh sách dài với badge `"Chưa đặt"`, thay bằng Empty State thanh lịch + thanh gợi ý đối tác đóng mặc định (có thể bấm mở xem nếu muốn).
- [ ] **AC-5 (Quality Gates)**: `npm run i18n:sort && npm run i18n:check`, `npm run type-check`, `eslint`, `typography-contract.test.ts`, và toàn bộ unit tests `trip-management` & `chat` đều PASS.

---

## 2. Architecture & Service Boundaries

### 2.1 Interaction Diagram / Data Flow

```text
apps/web/tripsense
├── /trips (TripsScreen + CreateTripDialog)
│   └── POST /api/trips ──────────────────────────────> [API Gateway] -> [trip-service]
│
├── /trips/[tripId] & /ai-planner
│   ├── MindtripItineraryView (fix daysCount interpolation)
│   ├── TripIdeasPanel + AddIdeaPlaceDialog
│   │   ├── GET /api/places/search & /api/places/me/saved -> [Gateway] -> [place-service]
│   │   └── PUT /api/trips/{tripId}/places/{placeRef}     -> [Gateway] -> [trip-service]
│   └── TripBookingsPanel + useTripBookings (active-only filter)
│       ├── GET /api/hotels/bookings                      -> [Gateway] -> [trip-service]
│       ├── GET /api/restaurants/reservations/my          -> [Gateway] -> [trip-service]
│       └── GET /api/rentals/my-bookings                  -> [Gateway] -> [trip-service]
```

### 2.2 Service Ownership & Communication

| Component | Status in Repo | Responsibility | Communication |
| --- | --- | --- | --- |
| `apps/web/tripsense` | `IMPLEMENTED` | Cải thiện UI/UX form tạo trip, modal thêm ý tưởng, lọc active bookings & làm gọn UI tab Đơn đặt, sửa lỗi `{{count}}`. | Existing REST APIs via `apiClient` |
| `services/trip-service` | `IMPLEMENTED` | Không sửa code trong feature này (giữ nguyên toàn bộ API & DB). | Read/Write via existing endpoints |
| `services/place-service` | `IMPLEMENTED` | Không sửa code; dùng lại `searchPlaces` và `listSavedPlaces`. | Read-only via existing endpoints |

### 2.3 Architecture Guardrails Verification

- [x] Mọi call từ frontend đi qua `apiClient` -> `services/api-gateway`.
- [x] Không query chéo database, không thay đổi schema hay migration.
- [x] Tuân thủ [ERROR_HANDLING_AND_LOGGING_STANDARDS.md](../ERROR_HANDLING_AND_LOGGING_STANDARDS.md) (`getSafeErrorMessage`, không lộ raw server error).
- [x] Tuân thủ [I18N_STANDARDS.md](../I18N_STANDARDS.md) (100% parity `en.json` / `vi.json`, `npm run i18n:check`).
- [x] Tuân thủ [UX_FEEDBACK_GUIDELINES.md](../UX_FEEDBACK_GUIDELINES.md) và `web-ui-component-patterns` (semantic tokens, font ≥ 11px).

---

## 3. API & Component Contracts

### 3.1 Existing Backend Endpoints Reused (Zero Backend Changes)

| Component | Client API Helper | Gateway Endpoint | Purpose |
| --- | --- | --- | --- |
| `CreateTripDialog` / `TripManagementView` | `createTrip` | `POST /api/trips` | Tạo chuyến đi mới (kèm `[FLEXIBLE_DATES:...]` trong `notes` nếu chọn Linh hoạt) |
| `AddIdeaPlaceDialog` | `searchPlaces`, `listSavedPlaces` | `GET /api/places/search`, `GET /api/places/me/saved` | Tìm địa điểm hoặc chọn từ danh sách đã lưu |
| `AddIdeaPlaceDialog` | `addPlaceToTrip` | `PUT /api/trips/{tripId}/places/{placeRef}` | Lưu địa điểm vào Ý tưởng của chuyến đi |
| `useTripBookings` | `hotelApi("/bookings")`, `getMyRestaurantReservations()`, `getMyRentalBookings()` | `/api/hotels/bookings`, `/api/restaurants/reservations/my`, `/api/rentals/my-bookings` | Tải đơn đặt hiện có của user và lọc client-side chỉ giữ đơn còn hiệu lực |

### 3.2 Frontend Component & Helper Contracts

```ts
// hooks/use-trip-bookings.ts
export function isBookingActiveAndUnexpired(
  candidate: {
    vertical: TripBookingVertical;
    status?: string | null;
    startDateIso?: string | null;
    endDateIso?: string | null;
    expiresAtIso?: string | null;
  },
  nowMs?: number,
): boolean;
```

- **Quy tắc `isBookingActiveAndUnexpired` (mặc định `nowMs = Date.now()`):**
  1. Chuẩn hóa `status = (candidate.status || "").toUpperCase()`.
  2. Loại bỏ ngay các trạng thái terminal/inactive:
     `EXPIRED`, `CANCELLED`, `REJECTED`, `NO_SHOW`, `CHECKED_OUT`, `RETURNED`.
  3. Nếu `status === "HELD"` và có `expiresAtIso`: nếu `Date.parse(expiresAtIso) <= nowMs` → loại bỏ.
  4. Kiểm tra thời gian sử dụng (`todayStartMs` theo ngày local hiện tại):
     - **HOTEL**: `effectiveEnd = parseDateMs(endDateIso ?? startDateIso)`; nếu `effectiveEnd !== null && effectiveEnd < todayStartMs` → loại bỏ.
     - **RENTAL**: nếu `status !== "IN_USE"` và `effectiveEndMs = parseInstantOrDayEndMs(endDateIso ?? startDateIso)` `< nowMs` → loại bỏ (nếu đang `IN_USE` vẫn giữ hiện để user theo dõi trả xe).
     - **RESTAURANT**: `startMs = parseInstantOrDayEndMs(startDateIso)` — nếu `< todayStartMs` (đã qua ngày đặt bàn) → loại bỏ.

```ts
// components/trip-dialogs.tsx (or dedicated add-idea-place-dialog.tsx)
export interface AddIdeaPlaceDialogProps {
  open: boolean;
  trip: TripResponse | null;
  existingIdeaRefs: string[];
  onOpenChange: (open: boolean) => void;
  onIdeaAdded?: (place: Place) => void;
}
```

---

## 4. Data Model & Migrations

- **Không có thay đổi Database hay Flyway migration** trong feature này.
- Chế độ **Linh hoạt** trong `CreateTripDialog` lưu ngày dự kiến qua `resolveFlexibleDates(durationDays, flexibleMonths)` và gắn token `[FLEXIBLE_DATES:${durationDays}:${flexibleMonths.join(",")}]` vào `notes` (dùng chung chuẩn đang được [trip-preferences-panel.tsx](file:///Users/lebao/Working/Team-Projects/tripsense-platform/apps/web/tripsense/src/features/trip-management/components/panels/trip-preferences-panel.tsx) và [trip-detail-screen.tsx](file:///Users/lebao/Working/Team-Projects/tripsense-platform/apps/web/tripsense/src/features/trip-management/components/trip-detail-screen.tsx#L571) đọc và hiển thị).

---

## 5. Security & Trust Boundaries

| Risk Area | Mitigation Strategy |
| --- | --- |
| **Authorization / IDOR** | `addPlaceToTrip` gọi `PUT /api/trips/{tripId}/places/{placeRef}` đã được `trip-service` kiểm tra quyền sở hữu/biên tập chuyến đi theo JWT; UI cũng ẩn nút chỉnh sửa khi `canEdit === false`. |
| **Error Sanitization** | Mọi lỗi từ `searchPlaces`, `listSavedPlaces`, `addPlaceToTrip`, hoặc `createTrip` đều đi qua `getSafeErrorMessage(err)` (không bao giờ lộ raw backend trace). |
| **Aborted Async Search** | `AddIdeaPlaceDialog` dùng `AbortController` + debounce `300ms` khi user gõ tìm địa điểm để tránh race condition. |

---

## 6. Devil's Advocate & Technical Trade-offs

| Khía cạnh | Thách thức / Rủi ro | Giải pháp & Trade-off đã chọn |
| --- | --- | --- |
| **Gợi ý đối tác trong `TripBookingsPanel`** | Trước đây `partner-stays-and-rentals-recs.test.tsx` kiểm tra `bookings-readiness-hotels` / `bookings-readiness-rentals` / `bookings-optional-dining` hiện sẵn; nhưng thực tế user thấy quá vồ vập khi mở trip mới. | **Chọn**: Giữ tính năng đặt phòng/xe đối tác trong 1 **accordion/toggle thu gọn mặc định** (`isSuggestionsOpen = false`) với dòng tóm tắt tinh tế 1 hàng (*"Khám phá dịch vụ đối tác phù hợp chuyến đi"* — không còn badge cam `"Chưa đặt"` ép buộc). Khi user bấm mở mới render các section trên. Cập nhật lại test cho phản ánh đúng hành vi mới này. |
| **Tách riêng `AddIdeaPlaceDialog` vs tái sử dụng `AddItemDialog`** | `AddItemDialog` gắn chặt với `day: ItineraryDayResponse` (thêm thẳng vào lịch trình Ngày X). Thêm ý tưởng là lưu địa điểm vào `trip_places` (chưa cần gán ngày). | **Chọn**: Tạo `AddIdeaPlaceDialog` gọn nhẹ chuyên cho Ý tưởng (dùng chung pattern tìm kiếm + `Đã lưu` + category chips), hiển thị trạng thái `Đã thêm` với các `placeRef` đã có trong `existingIdeaRefs` để tránh thêm trùng. |
| **Sửa `CreateTripDialog` vs thay bằng `CreateTripModal`** | `CreateTripModal` (trong `components/chat/modals/`) thiên về prompt AI để nhảy sang chat, không có trường nhập Tên chuyến đi, Ngân sách và Ghi chú. | **Chọn**: Giữ `CreateTripDialog` làm form tạo trip thủ công đầy đủ cho `/trips`, nhưng nâng cấp toàn bộ UX bằng dữ liệu `POPULAR_DESTINATIONS`, chế độ `Linh hoạt` thật, `Stepper` số người, format `VND`, và visual polish chuẩn Mindtrip. |
| **Phân tách booking giữa các chuyến đi** | Nếu chưa đụng backend (`trip_id` + `destination`), đơn đặt cùng thành phố ở khác tháng vẫn có thể khớp heuristic cũ. | **Giữ nguyên Out-of-Scope theo yêu cầu user** ("riêng phần hiển thị booking nào cho chuyến đi nào sẽ bàn chi tiết sau"), chỉ xử lý triệt để lọc **Active-Only** và làm đẹp UI tab Đơn đặt ở pha này. |

---

## 7. Phased Implementation Tasks & Verification

### Phase 1: Bugfix & `CreateTripDialog` Overhaul
- [x] **Task 1.1**: Sửa `mindtrip-itinerary-view.tsx` dòng 1147 thành `{t("trip.daysCount", { count: daysCount })}`.
- [x] **Task 1.2**: Thiết kế lại `create-trip-dialog.tsx` & đồng bộ `trip-management-view.tsx`:
  - Cột trái cập nhật ảnh bìa động theo điểm đến (`coverImageForDestination` / `POPULAR_DESTINATIONS`), nút `X` đặt góc trên phải.
  - Điểm đến tích hợp autocomplete `POPULAR_DESTINATIONS` (có chip gợi ý nhanh khi focus + lọc khi gõ).
  - Thời gian chuyển đổi thật giữa `Ngày cụ thể` (2 input ngày thoáng rộng) và `Linh hoạt` (chọn số ngày + tháng dự kiến, sinh `[FLEXIBLE_DATES:...]`).
  - Số người dạng stepper `− / +`, Ngân sách có suffix `VND` cố định + chip mức ngân sách gợi ý + preview số tiền format chuẩn.
  - Validation theo `touched` / `attemptedSubmit` (không hiện sẵn lỗi đỏ khi mới mở), bỏ icon `<Mic />` chết, và pill đáy form tính động số ngày/đêm thực tế.

### Phase 2: `AddIdeaPlaceDialog` & `TripIdeasPanel`
- [x] **Task 2.1**: Tạo `AddIdeaPlaceDialog` (`apps/web/tripsense/src/features/trip-management/components/add-idea-place-dialog.tsx`) hỗ trợ tìm địa điểm (`searchPlaces`), tab `Đã lưu` (`listSavedPlaces`), lọc danh mục, hiển thị `Đã thêm` nếu trùng `existingIdeaRefs`, và gọi `addPlaceToTrip` + `dispatchTripIdeasUpdated`.
- [x] **Task 2.2**: Nâng cấp `TripIdeasPanel` (`trip-ideas-panel.tsx`):
  - Empty state dùng button chính **`+ Thêm ý tưởng`** (`onAddIdea`), giữ `Hỏi AI gợi ý địa điểm` thành nút phụ nhẹ (nếu có).
  - Header danh sách khi `ideas.length > 0` có nút **`+ Thêm ý tưởng`**.
- [x] **Task 2.3**: Kết nối `AddIdeaPlaceDialog` vào `TripDetailScreen` và `TripDetailPanel` (bao gồm cả nút `+ Thêm địa điểm` ở thanh Ý tưởng trên `MindtripItineraryView`).

### Phase 3: Active-Only Bookings Filter & Subtle `TripBookingsPanel` UI
- [x] **Task 3.1**: Cập nhật `use-trip-bookings.ts`:
  - Lưu thêm `expiresAtIso` từ `HotelBooking.expires_at`.
  - Bổ sung `isBookingActiveAndUnexpired` và lọc chỉ giữ đơn còn hiệu lực trong `tripBookings` / `otherBookings`.
- [x] **Task 3.2**: Cập nhật `trip-bookings-panel.tsx`:
  - Dịch badge trạng thái (`CONFIRMED`, `HELD`, `PENDING`, `REQUESTED`, `CHECKED_IN`, `IN_USE`) qua i18n EN/VI.
  - Khi chưa có đơn đặt (hoặc còn thiếu dịch vụ), hiển thị Empty State thanh lịch + thu gọn mặc định khối gợi ý đối tác vào 1 nút mở rộng tinh tế (không bung sẵn 3 danh sách với badge `"Chưa đặt"`).
- [x] **Task 3.3**: Cập nhật `src/locales/en.json`, `src/locales/vi.json`, và cập nhật/bổ sung unit tests (`use-trip-bookings.test.ts`, `trip-detail-panels.test.tsx`, `partner-stays-and-rentals-recs.test.tsx`, `mindtrip-itinerary-view.test.tsx`, `create-trip-dialog.test.tsx`, `add-idea-place-dialog.test.tsx`).

### Verification Commands
```bash
cd apps/web/tripsense
npm run i18n:sort && npm run i18n:check
npm run type-check
npx eslint --quiet src/features/trip-management/ src/components/chat/trip-detail-panel.tsx
npx vitest run src/app/__tests__/typography-contract.test.ts \
  src/features/trip-management/ \
  src/components/chat/__tests__/trip-detail-panel.test.tsx
```

---

## Verification Record (2026-12-10)

- `cd apps/web/tripsense && npm run i18n:check`: **PASS** (`en.json` & `vi.json` schema parity & A → Z order)
- `cd apps/web/tripsense && npm run type-check`: **PASS** (`tsc --noEmit`, 0 errors)
- Targeted `npx eslint` on all modified/created files: **PASS** (0 errors)
- `npx vitest run src/app/__tests__/typography-contract.test.ts src/features/trip-management/ src/components/chat/__tests__/trip-detail-panel.test.tsx`: **PASS — 22/22 test files, 99/99 tests passed**

```text
STATUS: DONE
```
