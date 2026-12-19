# Mobile: khám phá và đóng góp địa điểm tại chỗ

`STATUS: WAITING_FOR_HUMAN_APPROVAL`

- Phạm vi: `apps/mobile/tripsense`, `services/place-service`, `services/api-gateway`, màn duyệt admin trên web
- Ngày tạo: 2026-12-02

## 1. Ý tưởng và kết luận

Ý tưởng: người dùng đến một nơi chưa có trong dữ liệu thì hệ thống tự lấy thông tin (tên, rating, đánh giá) từ API địa điểm và lưu lại.

**Làm được về kỹ thuật, không nên làm theo kiểu tự động lưu ngầm toàn bộ.** Đề xuất: app gợi ý khi đang mở, người dùng xác nhận, rating và đánh giá là của chính người dùng TripSense.

| Vấn đề của bản "tự động sync" | Hệ quả |
| --- | --- |
| GPS sai 10–100 m, trong nhà càng sai | Gán nhầm quán, tạo trùng |
| Theo dõi vị trí nền | Hao pin; Google Play chỉ duyệt khi là chức năng cốt lõi, có khai báo, video và thông báo trong app |
| Dữ liệu cá nhân | Luật 91/2025/QH15 và NĐ 356/2025 (hiệu lực 01/01/2026); dữ liệu vị trí cần đồng ý rõ ràng. Cần xác nhận phân loại "nhạy cảm" theo NĐ 356 |
| Điều khoản Google Maps Platform | Cấm lưu tên, địa chỉ, đánh giá và dựng kho địa điểm riêng. Chỉ `place_id` lưu vô thời hạn, toạ độ tối đa 30 ngày |
| Chi phí | Mỗi người đi đường đều gọi API trả phí |

## 2. Hiện trạng (kiểm trên `origin/dev`)

- `PlaceSearchServiceImpl.searchPlaces`: kết quả cục bộ thiếu hoặc cũ thì gọi ZioMap, `upsertProviderPlace` vào MongoDB rồi đánh chỉ mục. Tức là "lazy sync" **đã có cho tìm kiếm**.
- `getNearbyPlaces` (`GET /api/places/nearby`) chỉ đọc MongoDB, không hỏi nhà cung cấp.
- Mobile đã có `geolocator` và quyền vị trí khi đang dùng.
- Admin đã có catalog địa điểm và reverse geocode, dùng lại được cho duyệt.

### Rủi ro hiện hữu cần kiểm tra trước (Phase 0)

ZioMap trả `place_id` dạng Google (`ChIJ…`) và ảnh từ `lh3.googleusercontent.com`. Hệ thống đang lưu tên, rating và ảnh (Cloudinary). Nếu nguồn là Google Places thì việc lưu này có thể vi phạm điều khoản, kể cả khi đi qua bên trung gian. Chưa đọc được điều khoản của ZioMap: **cần nhóm xác nhận bằng văn bản**.

**Cập nhật 2026-12-02 (thông tin người dùng cung cấp, chưa phải văn bản chính thức):**

- ZioMap mô phỏng Google Places API (Autocomplete, Text Search, Nearby Search, Place Details), dùng API key trả trước.
- Bản tóm tắt cho rằng dữ liệu đến từ Google nên chịu điều khoản Google Maps Platform, và ZioMap không đứng ra chịu trách nhiệm nếu có tranh chấp. Nguồn chủ yếu là bài trong nhóm Facebook.
- Chưa tìm thấy trang điều khoản chính thức của ZioMap. `Nearby Search` chưa được kiểm chứng: `ZioMapProvider` hiện chỉ gọi text-search, details, photos và autocomplete.
- Vietmap và Goong được gợi ý làm nhà cung cấp có pháp nhân và SLA. **Có hợp đồng không đồng nghĩa được phép lưu dữ liệu**: phải đọc điều khoản lưu trữ của từng bên trước khi chọn (chưa đọc).
- Không dựa vào giả định "dự án học tập thì được lưu": phần lưu trữ trong chính sách Places API đã đọc không nêu ngoại lệ nào như vậy.

Phương án nguồn nền được phép lưu: OpenStreetMap (ODbL, bắt buộc ghi công, có điều kiện share-alike) hoặc bộ dữ liệu mở như Overture Maps / Foursquare OS Places (cần đọc giấy phép và đo độ phủ ở Đà Nẵng).

## 3. Luồng đề xuất (v1)

```text
Mở app / bấm "Tôi đang ở đây"      (chỉ foreground)
  -> POST /api/places/discover {lat, lng, accuracyM}
       accuracy > 50 m  -> yêu cầu thử lại
       1. Mongo trong 75 m            -> có: "Bạn đang ở X?" (check-in, đánh giá)
       2. chưa có: hỏi nhà cung cấp phía server (cache theo ô lưới)
       3. vẫn chưa có: "Thêm địa điểm này"
  -> người dùng nhập tên, loại, ảnh, đánh giá -> PENDING
  -> admin duyệt -> PUBLISHED -> vào tìm kiếm và gợi ý
```

Trong phạm vi: foreground, xác nhận thủ công, duyệt admin, chống trùng.
Ngoài phạm vi: theo dõi nền, lưu lịch sử di chuyển, sao chép đánh giá của Google.

## 4. API và dữ liệu

| Method | Path | Quyền | Ghi chú |
| --- | --- | --- | --- |
| POST | `/api/places/discover` | USER | Trả `matches[]`, `candidates[]`; không lưu toạ độ theo người dùng |
| POST | `/api/places/contributions` | USER | Tạo đề xuất `PENDING` |
| GET | `/api/places/contributions/mine` | USER | Chỉ của chính mình |
| GET | `/api/admin/places/contributions` | ADMIN | Hàng chờ duyệt |
| POST | `/api/admin/places/contributions/{id}/approve` hoặc `/reject` | ADMIN | Duyệt thì tạo `Place` |

MongoDB (thuộc `place-service`):

- `place_contributions`: `id, userId, name, category, location (2dsphere), accuracyM, note, rating, photoIds, status, rejectReason, createdPlaceId, createdAt, reviewedAt`
- `place_discovery_cells`: `cellKey, checkedAt, expiresAt` (TTL), để không gọi nhà cung cấp lặp lại cho cùng ô

Chống trùng: trong 75 m và tên gần giống (bỏ dấu tiếng Việt) thì gợi ý địa điểm có sẵn thay vì tạo mới.

## 5. Bảo mật và lạm dụng

- Xin quyền lúc người dùng bấm, giải thích mục đích; từ chối thì app vẫn dùng được.
- Không log toạ độ; không lưu vết di chuyển.
- Khoá API chỉ ở backend.
- Giới hạn: 30 lần `discover`/giờ và 5 đóng góp/ngày mỗi người.
- Từ chối vị trí giả (`Position.isMocked`) và độ chính xác kém. Kiểm tra phía client không đủ tin, nên vẫn cần duyệt.
- `userId` lấy từ JWT, không nhận từ body (chống IDOR).
- Ảnh người dùng: giới hạn dung lượng, loại file, xoá EXIF.

## 6. Kế hoạch

| Phase | Nội dung | Ước lượng (1 người) |
| --- | --- | --- |
| 0 | Xác nhận điều khoản ZioMap; thử độ phủ OSM / dữ liệu mở quanh Đà Nẵng | 2–3 ngày |
| 1 | `discover` + đóng góp + chống trùng + test (backend) | 4–5 ngày |
| 2 | Màn "Tôi đang ở đây", form thêm địa điểm, trạng thái đóng góp (mobile) | 4–5 ngày |
| 3 | Hàng chờ duyệt (web admin) | 2–3 ngày |
| 4 | Thử thực địa 10–20 địa điểm, chỉnh bán kính | 2 ngày |
| Sau | Gợi ý theo lượt ghé khi chạy nền (opt-in) | Chỉ khi v1 được dùng |

Bản rút gọn để demo đồ án: Phase 1–2, duyệt bằng catalog admin có sẵn (khoảng 1–1,5 tuần).

## 7. Tiêu chí chấp nhận

- [ ] Từ chối quyền vị trí không làm hỏng app.
- [ ] Đứng cạnh địa điểm đã có thì không tạo bản trùng.
- [ ] Đóng góp chưa duyệt không xuất hiện với người khác.
- [ ] Không có toạ độ người dùng trong log.
- [ ] Gọi lại trong cùng ô lưới không gọi nhà cung cấp lần nữa.

## 8. Câu hỏi cần bạn quyết

1. Duyệt thủ công (đề xuất) hay tự xuất bản?
2. Nguồn nền: giữ ZioMap (sau khi xác nhận điều khoản) hay chuyển sang dữ liệu mở?
3. Làm trong đồ án hay ghi vào hướng phát triển?

## Nguồn

- [Places API: chính sách](https://developers.google.com/maps/documentation/places/web-service/policies)
- [Google Play: vị trí chạy nền](https://support.google.com/googleplay/android-developer/answer/9799150)
- Nghị định 356/2025/NĐ-CP, Luật 91/2025/QH15 (mới xem tiêu đề và trích đoạn tìm kiếm, chưa đọc toàn văn)
