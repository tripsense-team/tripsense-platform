# Cắm cờ: hỏi từng thành viên có đến không rồi mới vẽ đường — Specification & Implementation Plan

`STATUS: APPROVED` (người dùng duyệt 2026-12-07)

- **Created Date**: 2026-12-07
- **Affected Components**: `services/trip-service`, `apps/mobile/tripsense`, `apps/web/tripsense`
- **Liên quan**: [group-live-routes](./group-live-routes.md), [live-map-realtime-and-reroute](./live-map-realtime-and-reroute.md)

## 1. Yêu cầu
Khi có người cắm cờ, thành viên khác được hỏi có muốn tới đó không. Chỉ khi trả lời có thì mới vẽ đường của người đó tới cờ.

## 2. Thiết kế
| Hạng mục | Nội dung |
| --- | --- |
| Người cắm cờ | Tự tính là "đến" |
| Người khác | Thấy hộp hỏi: tên người cắm, tên điểm, nút **Đến đó** và **Không** |
| Chưa trả lời hoặc "Không" | Vẫn hiện vị trí của họ, không vẽ đường, không tính khoảng cách |
| Đổi ý | Bấm lại được bất cứ lúc nào khi cờ còn |
| Cờ mới hoặc dời cờ | Câu trả lời cũ bị xóa, hỏi lại |
| Chưa chia sẻ vị trí mà chọn "Đến đó" | Nhắc bật chia sẻ; người dùng tự bật |
| Danh sách thành viên | Ghi rõ: đang đến, chưa trả lời, không đến |

**API**: `PUT /api/trips/{tripId}/live-location/meetup/response` với `{ meetupId, going }`. Câu trả lời trạng thái nhóm thêm trường trả lời của từng thành viên.

**Dữ liệu**: lưu tạm trong Redis, cùng hạn với cờ. Không có bảng hay migration.

## 3. Bảo mật và rủi ro
- Chỉ thành viên của chuyến đi được trả lời, và chỉ trả lời cho chính mình.
- `meetupId` cũ bị từ chối, tránh trả lời nhầm cờ.
- App hoặc web bản cũ không có hộp hỏi nên người dùng bản cũ (trừ người cắm cờ) sẽ không có đường; phải cập nhật cùng lúc.
- Lợi thêm: ít người cần tính đường hơn nên đỡ tốn lượt MapVina.

## 4. Tiêu chí nghiệm thu
- [ ] AC-1: Người được mời mở bản đồ nhóm thấy hộp hỏi khi có cờ.
- [ ] AC-2: Chọn "Đến đó" thì có đường riêng, màu riêng; chọn "Không" hoặc bỏ qua thì không có.
- [ ] AC-3: Dời cờ thì được hỏi lại.
- [ ] AC-4: Hoạt động giống nhau trên app và web, đủ vi và en.

## 5. Ngoài phạm vi
- Thông báo đẩy khi app đang đóng: người được mời chỉ thấy câu hỏi khi mở bản đồ nhóm.
- Chia sẻ vị trí khi app chạy nền hoặc tắt màn hình.

## 6. Kết quả triển khai (2026-12-07)

- Đã làm: trip-service (`PUT /api/trips/{tripId}/live-location/meetup/response`, `goingUserIds`/`declinedUserIds`, chỉ tính đường cho người đến), app Flutter và web (hộp hỏi, đổi ý, trạng thái thành viên, vi + en).
- Tương thích: máy chủ cũ không trả `goingUserIds` thì app/web coi mọi người đều đến và không hỏi.
- Chọn "Đến đó" khi chưa chia sẻ vị trí: chỉ mở hộp đồng ý, không tự bật.
- Kiểm chứng: test trip-service đạt; `flutter analyze` sạch, `flutter test` 479 đạt (4 bỏ qua); web vitest 92 đạt, tsc, eslint, i18n:check đạt.
- Chưa kiểm chứng: thử thực tế bằng hai tài khoản trên hai máy.
