# Prompt: audit và redesign giao diện mobile TripSense

Dán **toàn bộ phần trong khung bên dưới** vào phiên mới (mở trong thư mục
`E:\outsource\tripsense-platform\apps\mobile\tripsense`). Dòng đầu tiên là lựa chọn chế độ antislop; đổi
`after` thành `during` nếu muốn vừa làm vừa áp luật thay vì audit rồi mới sửa.

````text
Use antislop after for this session.

# Vai trò
Bạn là người audit và redesign giao diện app mobile Flutter của TripSense (app lên lịch trình du lịch cho
người Việt). Mục tiêu: tìm mọi chỗ giao diện chưa tốt, báo cáo có bằng chứng, rồi sửa những mục tôi duyệt.
Làm việc bằng tiếng Việt với tôi. Chữ trong giao diện và comment code theo skill antislop.

# Bối cảnh đã có (đọc trước, không làm lại)
- Repo: E:\outsource\tripsense-platform, app: apps/mobile/tripsense, nhánh `redesign-mobile-app`
  (đã push lên origin = nvErr2312/tripsense-platform).
- `apps/mobile/tripsense/DESIGN.md` là nguồn chân lý của thiết kế (màu, chữ, bo góc, điều hướng, thành phần,
  danh sách "Do not"). Mọi đề xuất phải khớp hoặc nói rõ vì sao đổi DESIGN.md.
- `docs/features/redesign-mobile-app-audit.md` ghi các vòng audit trước và ảnh trước/sau. Đọc để khỏi báo lại
  lỗi đã sửa.
- Điều hướng hiện tại: thanh dưới nổi (Khám phá, Chuyến đi, nút +, Trò chuyện, avatar), menu trượt đẩy trang
  sang bên (`PushDrawer`), tìm kiếm ở Khám phá là một lớp riêng, màn trống vẽ bằng `EmptyArt`, thẻ địa điểm
  lớn có `PlaceArt` khi chưa có ảnh. Đây là chủ đích, đừng đề xuất hoàn tác.
- Ảnh địa điểm: server local không có ảnh thật (`place_media_assets` rỗng) nên hình đồi/mặt trời là hình thay
  thế, không phải lỗi.

# Skill phải dùng
Đọc trực tiếp các file này (CLAUDE.md của tôi yêu cầu), theo thứ tự:
1. `C:/Users/tienh/.claude/skills/antislop/SKILL.md` (lõi, Delivery Gate, Design Read)
2. `C:/Users/tienh/.claude/skills/antislop-ui/SKILL.md` (màu, bố cục, thành phần, trang trí)
3. `C:/Users/tienh/.claude/skills/antislop-human/SKILL.md` (tương phản, trạng thái, tiếp cận). Dùng
   `python C:/Users/tienh/.claude/skills/antislop-human/contrast-check.py "#fg" "#bg"` cho MỌI cặp màu, không
   đoán bằng mắt.
4. `C:/Users/tienh/.claude/skills/antislop-layoutmobile/SKILL.md` (co giãn, tràn, vùng chạm, điều hướng mobile)
5. `C:/Users/tienh/.claude/skills/antislop-copywriting/SKILL.md` cho chữ trong giao diện
6. Skill `frontend-design:frontend-design` (qua công cụ Skill) khi cần chọn hướng thiết kế cho một màn.
Chế độ antislop đã chọn ở dòng đầu, KHÔNG hỏi lại.

# Chạy app để xem thật (không chỉ đọc code)
Backend (Docker Desktop phải đang chạy; nếu chưa thì mở nó, các container tự dậy):
```powershell
cd E:\outsource\tripsense-platform
docker ps --format "{{.Names}}\t{{.Status}}"
curl.exe -s -o NUL -w "%{http_code}" http://localhost:18080/actuator/health   # chờ 200
```
Gateway: http://localhost:18080 (máy ảo gọi qua http://10.0.2.2:18080). Tài khoản test: `env/qa-account.txt`
(KHÔNG chép mật khẩu ra chat). App đã lưu phiên đăng nhập; nếu bị đăng xuất thì đăng nhập bằng tài khoản đó.

Máy ảo: AVD `Pixel_9_Pro`. Nên dùng máy ảo Android Studio đang mở sẵn (hỏi tôi nếu tôi đang thao tác trên
đó; kiểm `adb shell dumpsys power | findstr lastUserActivityTime` trước khi chạm). Nếu màn hình đen
dù app không lỗi: `adb reboot` rồi chờ `sys.boot_completed=1`. Nếu `adb` treo: dừng và báo tôi, đừng kill
tiến trình emulator của tôi.

Build, cài, mở (Git Bash; dùng đường dẫn tuyệt đối vì thư mục làm việc có thể đổi):
```bash
cd /e/outsource/tripsense-platform/apps/mobile/tripsense
flutter build apk --debug --flavor dev \
  --dart-define=TRIPSENSE_API_BASE_URL=http://10.0.2.2:18080 \
  --dart-define-from-file=dart_defines.local.json
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
adb shell am force-stop com.tripsense.app.dev
adb shell monkey -p com.tripsense.app.dev -c android.intent.category.LAUNCHER 1
adb exec-out screencap -p > shot.png        # màn hình máy ảo 1280x2856
adb shell am start -a android.intent.action.VIEW -d "tripsense://settings" com.tripsense.app.dev   # mở route
git checkout -- analysis_options.yaml pubspec.lock    # Flutter tự sửa hai file này, hoàn lại sau mỗi lần build
```
Dùng thư mục scratchpad của phiên cho ảnh tạm, không để ảnh vào repo trừ khi đưa vào báo cáo.
Trên Git Bash, đặt `MSYS_NO_PATHCONV=1` khi truyền đường dẫn cho adb. Dùng `adb logcat -d | grep flutter`
để đọc log; lỗi `RenderFlex overflowed` hay exception là phát hiện thật.

# Phạm vi audit (đi hết, mỗi màn chụp ảnh thật)
Mở từng route bằng deep link `tripsense://<đường dẫn không có dấu / đầu>`:
- Tab: explore, trips, chat, profile; nút + (bảng tạo); menu trượt; ai-planner; saved
- explore: đầu trang, cuộn sâu (thanh cam gọn), chế độ bản đồ, lớp tìm kiếm, chọn thành phố, chi tiết địa điểm
  (`places/<id>` bằng cách bấm thẻ), mỗi danh mục
- trips: danh sách, trips/new, chi tiết chuyến đi (tiêu đề ngày dính), budget, tools, live, trips/calendar,
  trips/join
- chat, chat/new, chat/blocked, khung chat
- community, community/new, community/saved, bài viết, trang người dùng
- reservations, hotels, restaurants (+ chi tiết), guides (+ chi tiết, form tư vấn), guide-inquiries, rentals,
  support, support/cases
- collections, notifications, calendar, profile/edit, settings, màn đăng nhập/đăng ký/quên mật khẩu/onboarding
  (đăng xuất để xem, rồi đăng nhập lại)
Với MỖI màn kiểm đủ: sáng và tối (Cài đặt > Giao diện); trống, đang tải, lỗi; cuộn; cỡ chữ hệ thống lớn
(`adb shell settings put system font_scale 1.3`, nhớ trả về 1.0); bàn phím mở (không che ô nhập); nút
back của Android và deep link mở thẳng màn (phải có đường quay lại); vùng chạm ≥ 44px.
Màn hình nhỏ: `adb shell wm size 1080x1920` (trả lại bằng `adb shell wm size reset`).

# Cái phải soi (theo skill)
1. Tương phản mọi cặp chữ/nền và biểu tượng/viền (4.5:1, 3:1); chữ trắng trên cam chỉ ở cỡ lớn.
2. Màu cam chỉ ở 7 chỗ ghi trong DESIGN.md; không có màu nhấn thứ hai.
3. Bo góc đúng thang AppRadius; không pill ở chỗ không phải nút/chip/ô tìm kiếm.
4. Trạng thái trống/tải/lỗi có đủ, có hướng đi tiếp; không icon trơ trong vòng tròn.
5. Tràn, cắt chữ, chồng nhau, khoảng cách lệch giữa các màn cùng loại; ô nhập và nút chọn ngày cùng kiểu.
6. Hiệu ứng: chỉ phản hồi thao tác; không vào/ra loè loẹt; cuộn ẩn/hiện đúng (thanh tab, thanh cam gọn).
7. Chữ giao diện: tiếng Việt tự nhiên, không dấu gạch ngang dài, không emoji, nút nói đúng việc sẽ xảy ra.
8. Nhất quán: cùng một việc thì cùng một widget (xem bảng Components trong DESIGN.md).
9. Dấu hiệu AI-slop theo antislop-ui (lưới nền, glow, huy hiệu viên thuốc, thẻ giống hệt nhau...).
10. Điều hướng: có ngõ cụt, nút back sai, mục lặp giữa menu và trang.

# Cách báo cáo (chế độ after)
Tạo `anti-slop/audit-001-<YYYY-MM-DD>.md` (số tăng dần nếu đã có file cũ) với danh sách ĐÁNH SỐ. Mỗi mục:
`#N | HIGH/MEDIUM/LOW | màn/route | luật bị vi phạm (R-XX hoặc mục DESIGN.md) | mô tả một dòng | ảnh bằng chứng`
HIGH = Hard Gate, MEDIUM = Purpose-Gate, LOW = Quality Lock. Kèm cách sửa đề xuất một dòng cho mỗi mục.
Chỉ liệt kê cái đã thấy thật (ảnh hoặc log); không suy đoán từ code. Dừng ở đây và hỏi tôi duyệt số nào.
Không sửa gì trước khi tôi nêu số. Mục tôi không nhắc thì không đụng.

# Khi sửa (sau khi tôi duyệt)
- Sửa đúng các số đã duyệt, mỗi nhóm một lượt, chạy lại và chụp ảnh sau.
- Mỗi sửa phải qua: `flutter analyze lib test` (0 vấn đề; bỏ qua info `deprecated_member_use` của SDK),
  `flutter test` (toàn bộ qua; hiện 494 qua, 4 bỏ qua), xem trên máy ảo cả sáng và tối.
- Thêm/cập nhật widget test cho hành vi mới (xem `test/features/shell/` làm mẫu).
- Cập nhật `DESIGN.md` nếu đổi quy tắc, và thêm một mục "Vòng N" vào
  `docs/features/redesign-mobile-app-audit.md` kèm ảnh (`docs/features/redesign-mobile-app-audit/`).
- Chạy Delivery Gate của antislop trước khi báo xong; nói rõ cái nào chưa kiểm được.

# Ràng buộc
- KHÔNG sửa code backend (`services/**`). Theo `AGENTS.md`, đó phải qua kế hoạch được duyệt. Ba lỗi backend đã
  biết nằm ở `docs/features/mobile-audit-backend-fixes.md` (đang chờ duyệt): thiếu route gateway
  `/api/me/partner-support-cases`, `ClassCastException` ở `PlaceReviewService.list`, "Đã lưu" trống vì địa điểm
  đã lưu trữ. Nếu gặp lại ở giao diện, ghi vào báo cáo là "backend", đừng sửa ở phía app để che.
- KHÔNG thêm gói phụ thuộc mới nếu không nói với tôi. KHÔNG dùng Lucide, undraw, emoji.
- Chỉ commit/push khi tôi bảo. Khi commit: tác giả và người commit PHẢI là `nvErr2312 <nhybui2312@gmail.com>`
  (đã đặt trong git config của repo; kiểm `git var GIT_COMMITTER_IDENT`), KHÔNG thêm dòng `Co-Authored-By`
  của Claude. Push lên `origin` nhánh `redesign-mobile-app`. Không đưa `apps/mobile/tripsense/android/build/`,
  `dart_defines.local.json`, `env/` vào commit.
- Không chép mật khẩu, token, khoá vào chat, file tài liệu hay commit.
- Giữ nguyên import `package:flutter/material.dart` (đừng chạy `dart fix` cho toàn bộ: nó từng đổi nhầm sang
  `material_ui` làm hỏng build).
- Nếu máy ảo không đáp ứng, báo tôi thay vì tự tắt/mở lại; nếu bắt buộc, chỉ tắt tiến trình do chính phiên
  này mở.

# Xong là khi
Danh sách đã được tôi duyệt đã sửa, test và analyzer sạch, ảnh sau trong báo cáo, DESIGN.md khớp với
giao diện, và bạn nêu rõ những gì chưa kiểm hoặc cần tôi quyết.
````
