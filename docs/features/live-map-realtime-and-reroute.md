# Bản đồ nhóm: đường riêng từng người, tính lại khi lệch, mũi tên hướng, cập nhật nhanh — Specification & Implementation Plan

`STATUS: APPROVED` (người dùng duyệt 2026-12-07)

- **Created Date**: 2026-12-07
- **Affected Components**: `apps/mobile/tripsense`, `apps/web/tripsense`, `services/trip-service`, `services/place-service`
- **Liên quan**: [group-live-location](./group-live-location.md), [group-live-routes](./group-live-routes.md)

## 1. Vấn đề người dùng báo và nguyên nhân trong mã

| Vấn đề | Nguyên nhân đọc được từ mã |
| --- | --- |
| Không thấy rõ đường riêng của mỗi người khi cùng một cờ | Mỗi người đã có đường và màu riêng, nhưng đoạn đi chung được vẽ **đè khít lên nhau**, đường sau che đường trước. Ngoài ra người có vị trí cũ quá 30 s, hoặc khi một lần gọi tính đường lỗi (tạm ngưng 15 s), có thể không có đường. Chưa xác nhận trường hợp nào xảy ra lúc người dùng thử. |
| Đi lệch mà đường không đổi kịp | Server chỉ tính lại khi lệch quá **80 m** hoặc đường cũ quá 45 s; client chỉ hỏi đường mỗi **15 s**; lệch quá 150 m thì client vẫn vẽ nguyên đường cũ. Yêu cầu tính đường không gửi **hướng đang đi**, nên đường mới có thể bắt quay đầu. |
| Mũi tên hướng khó thấy hoặc không có | Chỉ vẽ khi máy báo hướng và được coi là đang chạy (≥ 0,7 m/s); mũi tên nhỏ. |
| Chấm chậm | GPS chỉ phát sau mỗi **10 m**; gửi lên tối đa mỗi **5 s**; hỏi vị trí nhóm mỗi **5 s**; chấm **của chính mình** cũng lấy từ server chứ không từ GPS tại máy; chấm nhảy cóc, không trượt. App ra nền hoặc tắt màn hình thì **ngừng gửi**. |

## 2. Mục tiêu và tiêu chí nghiệm thu

- [ ] AC-1: Hai người cùng đi một đoạn thì thấy hai đường song song, mỗi đường một màu.
- [ ] AC-2: Đi lệch đường quá 40 m (độ chính xác GPS ≤ 50 m) thì có đường mới trong khoảng 8 s khi dịch vụ đường đi hoạt động.
- [ ] AC-3: Đường mới ưu tiên hướng đang đi (nếu MapVina hỗ trợ, xem Phase 0).
- [ ] AC-4: Mỗi chấm đang di chuyển có mũi tên rõ chỉ hướng; dừng lại thì mũi tên mờ, giữ hướng cuối.
- [ ] AC-5: Chấm của mình đi theo GPS trong khoảng 1 s; chấm người khác trễ không quá khoảng 4 s khi mạng tốt, và trượt mượt giữa hai vị trí.

## 3. Thiết kế

| Hạng mục | Thay đổi | Nơi sửa |
| --- | --- | --- |
| Chấm của mình | Vẽ ngay từ GPS tại máy, không chờ server | app, web |
| Nhịp | GPS 10 m → 3 m; gửi 5 s → 2 s khi đang đi (server đã cho phép tối thiểu 2 s); hỏi nhóm 5 s → 2 s; đứng yên giữ nhịp cũ | app, web |
| Trượt chấm | Nội suy từ vị trí cũ sang mới | app, web |
| Mũi tên | Hướng lấy từ máy, thiếu thì tính từ hai vị trí gần nhất; mũi tên to hơn | app, web |
| Đường riêng | Dịch song song theo thứ tự thành viên (`line-offset`), đường của mình đậm hơn | app, web |
| Tính lại khi lệch | Client tự phát hiện mình lệch 2 lần liên tiếp thì hỏi đường ngay; ngưỡng server 80 → 40 m; khóa mỗi người 10 → 5 s | app, web, `trip-service` |
| Một người lỗi không chặn cả nhóm | Hiện một lần gọi lỗi là ngừng tính đường cho những người còn lại 15 s; đổi thành chỉ tạm ngưng sau 2 lỗi liên tiếp | `trip-service` (Phase 3) |
| Hướng đi | Gửi thêm hướng (tùy chọn) vào yêu cầu tính đường nội bộ, chuyển cho MapVina | `trip-service`, `place-service` |

**Hợp đồng**: API công khai không đổi. Endpoint nội bộ `/api/places/internal/route` thêm trường tùy chọn `headingDeg`. Không có bảng hay migration.

## 4. Bảo mật, chi phí, rủi ro
- Vị trí vẫn chỉ lưu tạm trong Redis với hạn như cũ; không ghi tọa độ vào log.
- Số yêu cầu mỗi người đang đi tăng khoảng 2,5 lần; tốn pin và dữ liệu hơn.
- Hạn mức tính đường giữ 30 lần/phút mỗi chuyến; nhiều người lệch cùng lúc thì có người phải chờ.
- MapVina đôi khi lỗi hoặc chậm quá 3 s (đã thấy ở local); khi đó không vẽ đường mới.

## 5. Ngoài phạm vi
- Chia sẻ vị trí khi app chạy nền hoặc tắt màn hình (cần quyền mới và thông báo thường trực).
- Đẩy vị trí bằng SSE/WebSocket thay cho hỏi định kỳ.
- Chỉ đường từng chặng bằng giọng nói.

## 6. Các phase và kiểm chứng
| Phase | Việc | Kiểm chứng |
| --- | --- | --- |
| 0 | Thử MapVina có nhận tham số hướng (`bearings`) không; không thì bỏ AC-3 | Gọi thử với tọa độ mẫu |
| 1 | Nhịp nhanh, chấm của mình từ GPS, trượt chấm, mũi tên (chỉ client) | Test + đi thử bằng A50s và A07 |
| 2 | Đường song song (chỉ client) | Test + hai máy cùng một cờ |
| 3 | Tính lại khi lệch và theo hướng (client + backend) | Test backend, đi lệch thử |

Phần app của Phase 1 và 2 chỉ cần cài lại APK; phần web và Phase 3 cần merge và deploy.

## 7. Kết quả triển khai (2026-12-07)
- Phase 0: MapVina nhận `bearings`; đổi hướng thì đường trả về đổi theo.
- Phase 1–3 đã viết xong ở app, web, `trip-service`, `place-service`.
- Hướng đi chỉ gửi khi đi xe máy/ô tô từ 1,5 m/s; đi bộ thì không. Không có đường hợp hướng thì hỏi lại không kèm hướng.
- Đạt: `flutter analyze` sạch, `flutter test` (469, bỏ qua 4); web vitest vị trí nhóm (87), tsc, eslint; `RouteDirectionsServiceTest` (13).
- `trip-service`: toàn bộ 311 test đạt (đã tải thư viện Maven, người dùng cho phép).
- **Chưa kiểm ngoài thực địa**: các ô AC để trống đến khi đi thử bằng hai điện thoại.

## 8. Lỗi không hiện đường đi sau khi cắm cờ (2026-12-07)
- Nguyên nhân: tài khoản MapVina hết hạn mức tính đường (200 lượt/ngày; còn 0, cấp lại khoảng 07:00 giờ Việt Nam).
- Tốn lượt vì: người đứng cách đường hơn 40 m bị tính lại liên tục (lỗi của đợt sửa trước); đường được tính lại mỗi 45 s; bảng khoảng cách gọi mỗi 15 s.
- Sửa: chỉ tính lại khi đã đi hơn 30 m và lệch quá 40 m, hoặc đường đã quá 10 phút; đường đang dùng được giữ trong Redis; bảng khoảng cách làm mới mỗi 2 phút; người vừa tắt màn hình vẫn được vẽ một đường từ vị trí cuối.
- Khoảng cách và thời gian trên app và web tính theo phần đường còn lại.
- Biểu tượng thành viên là ghim giọt nước, mũi nhọn chỉ đúng vị trí, hướng đi ở huy hiệu góc trên; zoom dưới 13 thì ghim nhỏ lại và ẩn tên (app và web).
- Hạn mức 200 lượt/ngày vẫn nhỏ; local và server đang dùng chung một khóa.
