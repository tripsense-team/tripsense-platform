# Chia sẻ hành trình TripSense lên Facebook

## Vị trí nút

Vào **Cộng đồng → Chia sẻ chuyến đi**, chọn **Công khai** rồi cuộn xuống cuối bản xem trước. Nút **Chia sẻ lên Facebook** nằm bên phải **Xác nhận & chia sẻ** trên màn hình rộng và ngay bên dưới trên điện thoại.

- Trên localhost chưa cấu hình HTTPS, bấm nút để đọc hướng dẫn. Đóng hộp thoại sẽ giữ nguyên bản nháp.
- Khi có HTTPS, nếu chưa có bài tương ứng, TripSense hỏi bạn có muốn đăng công khai lên Cộng đồng trước khi mở Facebook hay không. Bạn có thể hủy ở đây.
- Sau khi đã xác nhận đăng lên Cộng đồng, việc hủy trên Facebook không gỡ bài trên TripSense. Khi chia sẻ lại, dùng nút ở thẻ bài viết để mở đúng bài đã đăng.

## Khi nào có thể chia sẻ?

Bài viết phải là bản chia sẻ chuyến đi công khai đã lưu trên Community. Facebook cần một liên kết HTTPS dẫn tới đúng bài viết. Người nhận vẫn phải đăng nhập TripSense và có quyền xem bài.

| Môi trường | Kết quả |
| --- | --- |
| Chỉ chạy localhost | Sau khi đăng công khai, thông báo màu xanh giải thích cần liên kết HTTPS. Chức năng chia sẻ của thiết bị vẫn có trên thẻ bài viết. |
| Có địa chỉ HTTPS phù hợp, để trống App ID | Nút **Chia sẻ lên Facebook** mở trang chia sẻ liên kết của Facebook. |
| Có địa chỉ HTTPS phù hợp và App ID hợp lệ | Nút mở [Meta Share Dialog](https://developers.facebook.com/docs/sharing/reference/share-dialog/). |
| Bài riêng tư, không niêm yết hoặc đã gỡ | Không có nút Facebook. |
| App ID có ký tự sai định dạng | Sửa thành dãy số hợp lệ hoặc xóa giá trị để dùng cách chia sẻ không cần App ID. |

## Dùng trên localhost

Giữ trống hai biến dưới đây trong `apps/web/tripsense/.env.local` nếu chỉ có dữ liệu local.

```dotenv
NEXT_PUBLIC_SITE_URL=
NEXT_PUBLIC_FACEBOOK_APP_ID=
```

Không dùng tên miền production cho bài chỉ tồn tại trên máy. Việc đổi tên miền trong đường dẫn không chuyển bài lên máy chủ. Để bạn bè truy cập, bạn có thể đăng bài trên bản TripSense công khai đang dùng đúng dữ liệu. Luôn xem lại nội dung và đối tượng trước khi đăng.

## Bật trên bản web HTTPS

1. Mở bài bằng đường dẫn `/community/posts/{postId}` trên bản web HTTPS. Kiểm tra sau đăng nhập có đúng bài cần chia sẻ. Mã bài Community khác với mã chuyến đi trong màn hình soạn bài.
2. Đặt `NEXT_PUBLIC_SITE_URL` thành địa chỉ gốc của bản web này, gồm HTTPS và tên miền, không kèm đường dẫn hay tham số. Với GitHub Actions, dùng [Repository variables](https://github.com/tripsense-team/tripsense-platform/settings/variables/actions).
3. Để trống `NEXT_PUBLIC_FACEBOOK_APP_ID` nếu muốn chia sẻ liên kết trực tiếp. Nếu dùng Meta Share Dialog, lấy dãy số App ID tại [Meta Apps](https://developers.facebook.com/apps/) → **App settings → Basic**, kiểm tra App Domains và Website URL. Không đưa App Secret hoặc token vào biến công khai.
4. Build lại image web khi thay đổi biến trên GitHub. Với Next.js dev, khởi động lại dev server. Để tắt cả hai cách chia sẻ, xóa giá trị `NEXT_PUBLIC_SITE_URL` và build lại.

## Kiểm thử sau triển khai

- Chọn một chuyến đi thử, kiểm tra bản xem trước, xác nhận đăng công khai lên Community. Kiểm tra nút Facebook ở thông báo thành công, thẻ bài và trang chi tiết.
- Bấm nút, xem đúng liên kết rồi đóng Facebook. Community chỉ được có một bài. Người dùng tự xác nhận đăng trên Facebook.
- Thử mở liên kết trong cửa sổ riêng tư, đăng nhập lại và kiểm tra đúng bài. Bản xem trước của Facebook chỉ hiển thị thương hiệu TripSense.
- Đổi bài sang riêng tư hoặc gỡ bài. Tải lại và kiểm tra người khác không còn quyền xem qua liên kết cũ.
- Kiểm tra chức năng chia sẻ của thiết bị và sao chép đường dẫn khi trình duyệt không hỗ trợ chia sẻ.

Chạy kiểm thử tự động từ thư mục gốc của kho mã.

```sh
cd apps/web/tripsense
npm test -- facebook-
npm run i18n:check
npm run type-check
```

Xem [đặc tả và điều kiện kiểm thử](docs/features/facebook-trip-sharing.md).
