# Bật chia sẻ chuyến đi qua Facebook

## Kiểm tra ứng dụng Meta

1. Đăng nhập [Meta for Developers](https://developers.facebook.com/apps/) bằng tài khoản quản trị ứng dụng của nhóm. Nếu chưa có ứng dụng, chọn **Create App** và làm theo [hướng dẫn tạo ứng dụng](https://developers.facebook.com/docs/development/create-an-app/).
2. Chọn ứng dụng TripSense rồi vào **App settings → Basic**. Sao chép dãy số trong **App ID**. Không cần mở hoặc sao chép App Secret.
3. Kiểm tra **App Domains** có `tripsense.duckdns.org`. Nếu nhóm dùng tên miền khác, dùng đúng tên miền đang phục vụ web ở mọi bước sau.
4. Trong phần **Website**, kiểm tra **Site URL** là `https://tripsense.duckdns.org/`. Nếu chưa có phần này, chọn **Add platform → Website**. Lưu thay đổi và mở lại để kiểm tra.
5. Xác nhận ứng dụng cho phép dùng trang chủ HTTPS làm địa chỉ quay về từ hộp thoại. Kiểm tra bằng tài khoản có vai trò trong ứng dụng trước khi mở cho người dùng khác.

HTTPS hoạt động chỉ chứng minh trang web truy cập được. Trạng thái đăng ký với Meta phải kiểm tra trong [Basic Settings](https://developers.facebook.com/docs/development/create-an-app/app-dashboard/basic-settings/).

## Cấu hình web

Trong [GitHub Actions Variables](https://github.com/tripsense-team/tripsense-platform/settings/variables/actions), thêm hai **Repository variables**. Khi chạy local, đặt cùng tên biến trong `apps/web/tripsense/.env.local`.

| Biến | Giá trị |
| --- | --- |
| `NEXT_PUBLIC_FACEBOOK_APP_ID` | Dãy số App ID của ứng dụng Meta |
| `NEXT_PUBLIC_SITE_URL` | `https://tripsense.duckdns.org` |

Cả hai giá trị đều công khai trong bản web. Không đặt App Secret, access token hoặc thông tin đăng nhập ở đây. Khởi động lại dev server sau khi sửa môi trường local. Khi triển khai, build lại image web bằng workflow CD có thay đổi này. Chỉ restart container cũ sẽ không cập nhật biến đã đóng gói.

## Kiểm thử

- Tạo một chuyến đi thử và chọn **Share trip**. Kiểm tra bản xem trước và xác nhận đăng công khai lên Community.
- Bấm **Chia sẻ lên Facebook** trong thông báo thành công, thẻ bài viết hoặc trang chi tiết. Hộp thoại phải dẫn đến đúng `/community/posts/{postId}`. Đóng hộp thoại và kiểm tra Community vẫn chỉ có một bài.
- Kiểm tra liên kết trong cửa sổ riêng tư. Sau đăng nhập, người nhận có quyền phải mở được bài. Trang xem trước chỉ hiển thị thương hiệu TripSense.
- Chuyển bài sang riêng tư hoặc gỡ bài. Tải lại trang, kiểm tra nút biến mất và người không có quyền không xem được bài từ liên kết cũ.
- Nếu không thấy nút, kiểm tra hai biến lúc build, trạng thái PUBLIC, loại TRIP_SHARE, mã bài UUID, dữ liệu tóm tắt và chế độ mock đã tắt. Facebook cần truy cập được đường dẫn HTTPS công khai.
- Để tắt tính năng, xóa biến App ID và build lại web. Chia sẻ bằng thiết bị hoặc sao chép liên kết vẫn hoạt động.

Xem [đặc tả](docs/features/facebook-trip-sharing.md) và [Meta Share Dialog](https://developers.facebook.com/docs/sharing/reference/share-dialog/).
