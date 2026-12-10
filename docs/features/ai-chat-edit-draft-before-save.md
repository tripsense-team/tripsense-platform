# Sửa lịch trình ngay trong chat, chỉ lưu khi người dùng bấm lưu — Specification & Implementation Plan

`STATUS: APPROVED` (người dùng duyệt 2026-12-07, áp dụng cho app)

- **Created Date**: 2026-12-07
- **Affected Components**: `services/ai-service`, `apps/mobile/tripsense`. `trip-service` không đổi. Web giữ nguyên (xem mục 5).
- **Liên quan**: [ai-conversational-trip-intake-auto-commit](./ai-conversational-trip-intake-auto-commit.md) (hành vi tự lưu hiện tại), [mobile-planner-itinerary-preview](./mobile-planner-itinerary-preview.md)

## 1. Vấn đề
Người dùng nhờ AI đổi một điểm, AI ghi thẳng vào chuyến đi. Người dùng muốn chỉ sửa bản lịch trình trong chat, xem lại rồi mới lưu.

Nguyên nhân trong mã:
- `createTripProposal` tự lưu đề xuất khi cuộc trò chuyện đã liên kết chuyến đi.
- Các công cụ thêm, xóa, sửa, thay, sắp xếp điểm và ngày (`itinerary-management.ts`) ghi thẳng sang `trip-service`.

## 2. Thiết kế

| Hạng mục | Nội dung |
| --- | --- |
| Bật chế độ | App gửi thêm `saveMode: "manual"` trong yêu cầu chat. Không gửi thì giữ hành vi cũ |
| Không tự lưu | Ở chế độ này `createTripProposal` luôn để đề xuất ở trạng thái chờ |
| Sửa bản nháp | Thay các công cụ ghi thẳng bằng một công cụ `reviseTripDraft`: nhận thay đổi (thêm, thay, xóa, đổi giờ theo `itemKey`), máy chủ áp vào bản nháp mới nhất và tạo đề xuất mới. Điểm không được nhắc tới giữ nguyên |
| Lưu lần đầu | Như hiện nay (`CREATE_TRIP` hoặc `ADD_TO_LINKED_TRIP`) |
| Lưu bản sửa vào chuyến đã có điểm | Thêm hành động `REPLACE_LINKED_DAYS`: chỉ thay những ngày có thay đổi (`trip-service` đã hỗ trợ `REPLACE_DAYS`), tránh bị trùng điểm |
| App | Màn xem trước có nút "Lưu thay đổi", hỏi xác nhận trước khi thay |

## 3. Bảo mật và rủi ro
- Quyền sửa chuyến đi vẫn do `trip-service` kiểm tra; gửi kèm `expectedTripRevision` để không ghi đè thay đổi của người khác.
- Thay một ngày sẽ **mất** ghi chú sửa tay, bình luận và cảm xúc gắn với các điểm của ngày đó. Hộp xác nhận phải nói rõ.
- Mô hình AI có thể chọn sai công cụ; cần test với câu tiếng Việt.

## 4. Tiêu chí nghiệm thu
- [ ] AC-1: Nhờ đổi một điểm trên app thì chuyến đi chưa đổi; bản xem trước hiện điểm mới.
- [ ] AC-2: Các điểm không được nhắc tới giữ nguyên.
- [ ] AC-3: Bấm lưu thì chuyến đi đổi đúng, không trùng điểm.
- [ ] AC-4: Chuyến đi đã bị người khác sửa thì báo lỗi an toàn, không ghi đè.
- [ ] AC-5: Web hoạt động như cũ.

## 5. Cần người dùng chọn
1. Chỉ áp dụng cho **app** (đề xuất) hay cả web? Cả web thì phải sửa thêm giao diện web và thay đổi tính năng tự lưu đã được duyệt trước đó.
2. Máy chủ AI cũng tự tạo một **chuyến đi nháp rỗng** khi đủ thông tin. Đề xuất: đợt này giữ nguyên, làm sau nếu cần.

## 6. Kiểm chứng
Test `ai-service` cho chế độ thủ công và công cụ sửa nháp; widget test app; thử trên A07.

## 7. Kết quả triển khai (2026-12-07)
- Đã chọn: chỉ app; chuyến đi nháp rỗng giữ nguyên.
- `updateTripDetails` (tên, ngày, số người, ngân sách) vẫn ghi thẳng như cũ.
- Test đạt: `ai-service` 89, `flutter test` 474 (bỏ qua 4), `flutter analyze` sạch.
- Chưa kiểm với mô hình AI thật: AC-1 đến AC-4 chờ thử trên máy.
