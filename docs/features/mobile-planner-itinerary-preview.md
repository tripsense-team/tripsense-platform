# Kế hoạch AI trên app: bỏ chọn model, thêm xem trước lịch trình — Specification & Implementation Plan

`STATUS: APPROVED` (người dùng duyệt 2026-12-07)

- **Created Date**: 2026-12-07
- **Affected Components**: chỉ `apps/mobile/tripsense` (màn Kế hoạch). Không đổi backend, API, cơ sở dữ liệu hay web.

## 1. Yêu cầu
1. Bỏ nút chọn model (ví dụ "Gemini 3.8 Flash") ở đầu màn Kế hoạch.
2. Thay bằng nút xem trước lịch trình AI vừa tạo, để người dùng xem rõ và chỉnh trước khi thêm.

## 2. Thiết kế

| Hạng mục | Nội dung |
| --- | --- |
| Model | Bỏ nút và bảng chọn; luôn dùng model mặc định của server |
| Nút "Xem lịch trình" | Đúng chỗ nút model; mờ đi khi cuộc trò chuyện chưa có đề xuất; mở đề xuất **mới nhất** |
| Màn xem trước | Toàn màn hình: chọn ngày; mỗi điểm có ảnh, số thứ tự trong ngày, giờ, chi phí, địa chỉ |
| Chỉnh | Bỏ chọn những điểm không muốn lấy (API `apply` đã nhận `selectedItemKeys`) |
| Thêm | "Tạo chuyến đi" hoặc "Thêm vào chuyến đi" ngay trong màn xem trước |
| Nhờ AI sửa | Nút đưa về ô chat để gõ yêu cầu; đề xuất mới thay bản xem trước |

Ảnh địa điểm dùng lại bộ tra ảnh của màn lịch trình. Không tìm được ảnh thì giữ icon.

## 3. Giới hạn
- Đề xuất đến một lần khi AI tạo xong, nên **chưa xem được từng phần trong lúc AI đang lập**.
- Chưa sửa tên, giờ hay thứ tự điểm trong màn xem trước; việc đó làm sau khi đã tạo chuyến đi, hoặc nhờ AI.

## 4. Tiêu chí nghiệm thu
- [ ] AC-1: Không còn nút và bảng chọn model.
- [ ] AC-2: Có đề xuất thì mở được màn xem trước từ đầu màn Kế hoạch, ở bất kỳ vị trí cuộn nào.
- [ ] AC-3: Bỏ chọn điểm rồi tạo chuyến đi thì chuyến đi không có các điểm đó.
- [ ] AC-4: Không chọn điểm nào thì nút thêm bị khóa.
- [ ] AC-5: Lỗi khi thêm hiện thông báo an toàn, không hiện lỗi thô.
- [ ] AC-6: Chuỗi giao diện đủ vi và en.

## 5. Kiểm chứng
Widget test cho nút, màn xem trước và `selectedItemKeys` gửi đi; `flutter analyze`, `flutter test`; xem trên điện thoại.

## 7. Sửa sau khi người dùng thử (2026-12-07)
- Lỗi: nhờ AI đổi một điểm thì "Xem lịch trình" vẫn hiện đề xuất cũ, vì AI sửa thẳng vào chuyến đi.
- Sửa: đề xuất chưa lưu thì mở màn xem trước; đã lưu thì nút mở lịch trình thật của chuyến đi, tải mới.

## 6. Ghi nhận khi kiểm trên máy thật (2026-12-07)
- `ai-service` **tự lưu** lịch trình vào chuyến đi khi cuộc trò chuyện đã đủ thông tin và có chuyến đi liên kết. Khi đó màn xem trước chỉ xem ("Đã lưu vào chuyến đi", "Mở chuyến đi"); việc bỏ chọn (AC-3) chỉ áp dụng cho đề xuất chưa lưu.
- Muốn luôn chờ người dùng xác nhận thì phải đổi `ai-service` (ảnh hưởng cả web); chưa làm, cần duyệt riêng.
- Ảnh địa điểm chưa hiện ở local vì tài khoản ZioMap đã hết hạn mức (403).
