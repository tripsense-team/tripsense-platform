# Chia hóa đơn & sổ chi tiêu nhóm (Trip Expense Splitting) — Specification & Implementation Plan

`STATUS: IMPLEMENTING` · MVP (Phase 1–3) đã qua PostgreSQL/Redis Testcontainers, Flyway, kiểm thử web và Docker local (2026-12-13). Các pha mở rộng còn theo phạm vi riêng; ngân sách/bình luận/chốt sổ xem [đặc tả mở rộng](./trip-expense-budget-comments-and-finalization.md).

- **Owner Service**: `services/trip-service` (package mới `fu.tripsense.tripservice.expense`)
- **Scope amendment approved after PR #156 review**: Người dùng yêu cầu bỏ hoàn toàn bản sao chép Zalo/Messenger khỏi sổ chi tiêu. Các mô tả sao chép bên dưới là lịch sử kế hoạch, đã được thay thế bởi quyết định này; web không còn nút, helper, export hay locale tương ứng. Đồng thời sửa PATCH bảo toàn share, phân trang web và quy tắc rời trip theo hộ/số dư sau làm tròn, tiếp tục chặn khi có pending.
- **Affected Components**: `services/trip-service`, `apps/web/tripsense` (`features/trip-expenses` tích hợp vào `TripDetailScreen` `/trips/[tripId]` và `TripDetailPanel` `/ai-planner`); `apps/mobile/tripsense` (Phase 5). `services/api-gateway` **không đổi** — route `/api/trips/**` đã có (`GatewayRoutesConfig.TRIP_SERVICE_PATH`).
- **Roadmap**: hiện thực mục `D10 — Chi tiêu thực tế và chia tiền trip` trong [feature-priority-roadmap.md](../feature-priority-roadmap.md).
- **PR Boundaries**: Phase 1 Engine thuần → Phase 2 DB + API + SSE → Phase 3 Web (chế độ thường + chế độ dễ dùng) → Phase 4 Bổ sung v1.1 → Phase 5 Mobile → Phase 6 Tùy chọn (AI quét hóa đơn, VietQR).

---

## 0. Tóm tắt 1 phút (Dễ hiểu cho cả nhóm)

| Câu hỏi | Cách hoạt động |
| --- | --- |
| **Ghi những gì?** | Mỗi **khoản chi** chỉ cần 3 thông tin chính: **Ai trả** · **Bao nhiêu tiền** · **Chia cho ai**. |
| **Có mấy cách chia?** | Gọn trong **3 cách**: **Theo suất** (mặc định mỗi người 1 suất = chia đều; có thể đặt trẻ em 0,5 suất), **Số tiền cụ thể**, và **Theo món** (hóa đơn ăn uống có món riêng; VAT/phí/giảm giá tự chia theo tỷ lệ phần ăn). |
| **Chi phí riêng xử lý sao?** | 3 mức rõ ràng: **(1)** Món riêng trong bữa chung (chọn *Theo món*, ví dụ bia chỉ 2 người uống) · **(2)** Mua hộ 1 người (chỉ tích chọn người đó) · **(3)** **Chi riêng cá nhân** (chỉ mình thấy để tự theo dõi, không tính vào tiền nhóm). |
| **Người lớn tuổi dùng thế nào?** | **(1)** Không cần cài app hay tạo tài khoản: con cháu thêm là **“Người đi cùng”** và chọn **“Trả thay”** → tiền tự gộp về hộ gia đình. **(2)** Nếu các bác mở xem trực tiếp: bật **Chế độ dễ dùng** (chữ to ≥ 18px, không có nút xóa dễ bấm nhầm, gõ `170` gợi ý ngay chip `170.000 đ` / `1.700.000 đ` kèm đọc thành chữ tiếng Việt). **(3)** Hỗ trợ thói quen **đưa tiền mặt ứng trước** cho con cháu cầm chi. |
| **Tối ưu cho nhóm ra sao?** | Cuối chuyến app gom theo **hộ gia đình**, tách các cặp bù trừ trực tiếp rồi tìm phương án **ít lần chuyển khoản nhất** (làm tròn chẵn **1.000 đ** với VNĐ). |
| **Tường minh bằng cách nào?** | Mỗi người/hộ có bảng **“Vì sao ra con số này?”** liệt kê từng khoản, số suất, phần làm tròn, tiền đã ứng/đã chuyển, và nút **Sao chép gửi Zalo** rõ ràng cho cả nhà. |
| **Có chuyển tiền thật không?** | **Không.** App chỉ tính sổ và ghi nhận “đã chuyển / đã nhận”, không giữ tiền của người dùng. |

### Từ ngữ hiển thị trên giao diện (đời thường, không dùng từ kỹ thuật)

| Giao diện (Tiếng Việt) | Giao diện (English) | Tên trong code |
| --- | --- | --- |
| Khoản chi | Expense | `Expense` |
| Người trả | Paid by | `payerParticipantId` |
| Chia đều / Theo suất | Equal / By shares | `splitMethod = SHARES` |
| Chi riêng (chỉ mình thấy) | Personal (only visible to you) | `visibility = PERSONAL` |
| Người đi cùng (không dùng app) | Companion (no account) | `Participant.kind = GUEST` |
| Gộp thanh toán qua … | Settles via … | `settleViaParticipantId` |
| Còn được nhận / Còn phải trả / Đã hòa | You get back / You owe / Settled up | `netRoundedMinor > 0 / < 0 / == 0` |
| Hòa sổ | Settle up | `SettlementPlan` |
| Đã đưa / Đã chuyển · Đã nhận | Paid / Sent · Received | `Settlement` |

---

## 1. Goal & Requirements

### 1.1 Bối cảnh & hiện trạng codebase

Nhóm đi du lịch (bạn bè hoặc gia đình nhiều thế hệ có ông bà, trẻ nhỏ) cần sổ chi tiêu thực tế gắn liền với chuyến đi: nhập nhanh tại quán, minh bạch từng đồng nhưng lúc chuyển khoản cuối chuyến phải gọn nhẹ nhất.

**Hiện trạng kiểm tra thực tế trên codebase:**
- `services/trip-service` đã có `Trip` (`budgetAmount`, `budgetCurrency`), `TripMember` (`OWNER`, `EDITOR`, `VIEWER`), và kênh SSE `/api/trips/{tripId}/collaboration/events` (hỗ trợ phát sự kiện nhẹ sau commit theo mẫu `CollaborationRealtime.publishEngagementAfterCommit`). Chưa có bảng hay API chi tiêu.
- `apps/web/tripsense` hiển thị chi tiết chuyến đi tại **2 nơi dùng chung bộ sub-panel** (theo [trip-detail-ui-ux-overhaul.md](./trip-detail-ui-ux-overhaul.md)):
  1. Trang chi tiết chuyến đi `/trips/[tripId]` (`TripDetailScreen` trong `features/trip-management/components/trip-detail-screen.tsx` — cột phải có các ActionTile/panel `Ideas`, `Itinerary`, `Bookings`, `Media`, `Preferences`, `Calendar`).
  2. Ngăn kéo chuyến đi trong `/ai-planner` (`TripDetailPanel`).
  *(Lưu ý: khóa `trip.tabExpensesSplits` cũ trong `features/social-post/components/trip-sharing-workspace.tsx` thuộc màn tạo bài chia sẻ cộng đồng — **không** được hiển thị sổ tiền riêng tư của nhóm ra bài đăng công khai; nút giả ở màn chia sẻ đó sẽ được gỡ bỏ).*

### 1.2 Khái niệm cốt lõi & quy tắc nghiệp vụ

| Khái niệm | Quy tắc |
| --- | --- |
| **Participant (người trong sổ)** | Gồm `MEMBER` (thành viên có tài khoản trong trip, đồng bộ idempotent từ `TripMember`) và `GUEST` (người đi cùng không tài khoản như ông bà, trẻ nhỏ — do một thành viên tạo và quản lý). |
| **Suất mặc định (`default_weight`)** | Mặc định **`1`** cho tất cả mọi người (không tự ý giảm suất người lớn tuổi hay trẻ em). Nhóm có thể chủ động đổi (ví dụ trẻ em `0.5`). Đổi suất mặc định chỉ áp dụng cho khoản chi tạo mới về sau; khoản cũ giữ nguyên snapshot. |
| **Hộ thanh toán (`settle_via`)** | `GUEST` **bắt buộc** gắn `settle_via` vào một `MEMBER` (ví dụ Bà Năm → Chi; Bé Tí → An). Một `MEMBER` cũng có thể tùy chọn gắn `settle_via` vào `MEMBER` khác (vợ chồng gộp 1 người chuyển khoản). Tối đa **1 cấp** (đích không được trỏ tiếp đi đâu). |
| **Khoản chi (`Expense`)** | Gồm 1 người trả, tổng tiền, danh mục, thời gian, cách chia. Có 2 chế độ hiển thị: `GROUP` (tính vào sổ nhóm) hoặc `PERSONAL` (chi riêng cá nhân: chỉ người tạo thấy, không cộng vào số dư nhóm). Trường hợp 2 người cùng rút ví trả 1 hóa đơn: ở MVP ghi thành 2 khoản (hỗ trợ nhiều người trả trong 1 khoản ở v1.1). |
| **Thanh toán / Ứng tiền (`Settlement`)** | Ghi nhận “Hộ A đã đưa/chuyển cho Hộ B X đồng”. Dùng được cho **cả 2 tình huống**: **(1)** chuyển khoản hòa sổ cuối chuyến, VÀ **(2)** **đưa tiền mặt / ứng trước trong chuyến** (ví dụ bác lớn tuổi đưa 2.000.000 đ tiền mặt cho con cầm chi chung). |
| **Số dư (`net`)** | `net = (đã trả cho nhóm + đã đưa/chuyển đi) − (phần phải chịu + đã nhận về)`. Dương (`+`) = *còn được nhận lại*; Âm (`−`) = *còn phải trả thêm*; `0` = *đã hòa*. |

### 1.3 Ba cách chia (đã tinh gọn từ 5 xuống 3)

| Cách chia | Hiển thị UI | Dữ liệu đầu vào | Quy tắc tính |
| --- | --- | --- | --- |
| `SHARES` | **Chia đều** / **Theo suất** | Danh sách người tham gia + số suất `weight` (chọn “Chia đều” = mọi người `1` suất; chọn “Theo suất” = lấy `default_weight` hoặc sửa trực tiếp trên khoản đó) | Chia tỷ lệ thuận theo `weight` |
| `EXACT` | **Số tiền cụ thể** | Số tiền chính xác của từng người | Tổng các phần phải **bằng đúng** tổng hóa đơn; lệch → báo rõ *“Còn thiếu / Đang thừa X đ”* |
| `ITEMIZED` | **Theo món** | Các dòng `ITEM` (mỗi món chọn người ăn & suất, bắt buộc `Σ ITEM > 0`) + tùy chọn dòng `FEE` (VAT, phí phục vụ, ship) và `DISCOUNT` (giảm giá, voucher) | Kiểm tra `Σ ITEM + Σ FEE − Σ DISCOUNT == tổng hóa đơn`. Phân bổ từng món trước, sau đó gộp ròng `netAdjustment = Σ FEE − Σ DISCOUNT` phân bổ **1 lần duy nhất** theo tỷ lệ tiền món của từng người |

> [!TIP]
> Vì sao gộp `FEE − DISCOUNT` thành 1 lần phân bổ và xoay vòng ưu tiên làm tròn theo từng món?
> Nếu làm tròn món 100.000 đ chia 3 thành `(33.334, 33.333, 33.333)` rồi lại làm tròn riêng dòng VAT 10.000 đ theo cùng thứ tự, người đầu tiên sẽ nhận `+1 đ` **hai lần** (`36.668` so với `36.666` — lệch 2 đ dù ăn giống hệt nhau), hoặc giảm giá làm âm tiền. Gộp `netAdjustment` + xoay seed theo chỉ số dòng đảm bảo hai người ăn giống nhau lệch tối đa 1 đ và bảng sao kê cộng dọc/ngang khớp tuyệt đối.

### 1.4 Quy tắc tiền tệ & làm tròn (Bất biến toán học)

1. **Lưu số nguyên đơn vị nhỏ nhất** (`BIGINT amount_minor`): ví dụ `VND` có scale 0 (`1.700.000 đ` = `1700000`), `USD` có scale 2 (`$12.50` = `1250`). Tuyệt đối không dùng `double`/`float`.
2. **Chia từng khoản bằng Largest Remainder (Hamilton)**:
   - Lấy phần nguyên theo tỷ lệ, số đơn vị lẻ còn dư chia mỗi người `+1` theo thứ tự phần dư giảm dần.
   - Nếu phần dư bằng nhau (ví dụ chia đều `100.000 đ / 3`), điểm bắt đầu ưu tiên được **xoay vòng xác định theo `hash(expenseId, lineIndex)`** để không dồn toàn bộ `+1 đ` của cả chuyến đi vào người đứng đầu danh sách.
   - **Bất biến 1**: `Σ share_minor == amount_minor` cho mọi khoản chi.
   - **Bất biến 2**: `Σ net_exact_minor == 0` cho toàn bộ sổ.
3. **Làm tròn chẵn khi hòa sổ (`transfer_rounding_minor`)**:
   - Mặc định theo loại tiền của chuyến đi: **`1000` cho `VND`** (chẵn 1.000 đ, dễ đọc & dễ chuyển khoản), **`1` cho ngoại tệ có cent như `USD`/`EUR`/`SGD`** (chính xác tới 1 cent; OWNER có thể chỉnh nếu muốn).
   - **Quy tắc chống vòng lặp chuyển tiền lẻ**: Bắt buộc dùng phép chia Euclid **`Math.floorDiv(net, U)` và `Math.floorMod(net, U)`** (tuyệt đối không dùng toán tử `/` và `%` mặc định của Java vì số âm bị cắt về 0 làm đảo phần dư!), kết hợp Largest Remainder với thứ tự tie-break **cố định** `(representative.sortOrder, representative.id)`.
   - Vì mọi giao dịch gợi ý đều là bội số của `U`, `floorMod(net, U)` là bất biến qua các lần thanh toán → khi các hộ chuyển đúng theo gợi ý, số dư làm tròn giảm đơn điệu về `(0, 0, ..., 0)`, **không bao giờ sinh vòng lặp chuyển qua lại 1.000 đ**. Mỗi hộ lệch tối đa `< U` (≤ 999 đ với VNĐ) và phần lệch này được ghi rõ trong sao kê.

### 1.5 Thuật toán hòa sổ tối ưu cho nhóm (`SettlementOptimizer`)

Mục tiêu: hòa sổ toàn đoàn với **số lần chuyển khoản ít nhất**, chạy dưới 10 ms, cùng dữ liệu luôn ra cùng một kế hoạch.

1. **Gom theo hộ gia đình**: cộng số dư chính xác của các thành viên/người đi cùng có `settle_via` vào người đại diện hộ. (Ông bà, trẻ nhỏ không bao giờ xuất hiện trong danh sách phải tự đi chuyển tiền).
2. **Trừ các khoản đang chờ xác nhận (`PENDING_CONFIRMATION`)**: tính tạm vào kế hoạch để không gợi ý chuyển trùng (hiển thị nhãn *“Đang chờ xác nhận X đ”*); nếu bị từ chối thì kế hoạch tự khôi phục.
3. **Làm tròn số dư từng hộ** theo `transfer_rounding_minor` (§1.4.3) và loại các hộ có số dư `0`.
4. **Bước tối ưu 1 — Tách cặp đối xứng `(+X, −X)` trong `O(n log n)`**:
   - Nếu có hộ A được nhận đúng `+X` và hộ B phải trả đúng `−X`, ghép ngay 1 giao dịch `B → A: X`.
   - *Chứng minh bảo toàn tối ưu*: Trong mọi nghiệm tối ưu mà `A ∈ S_1` và `B ∈ S_2` (`S_1 ≠ S_2`, tổng mỗi nhóm bằng 0), việc tách `{A, B}` thành 1 nhóm riêng và gộp `(S_1 \ {A}) ∪ (S_2 \ {B})` luôn giữ nguyên số lượng nhóm con tổng 0 là 2 (thậm chí nhóm gộp còn có thể tách nhỏ thêm). Bước này giúp nhóm đông 20–30 người có nhiều mức chia đều giảm số nút còn lại xuống rất nhỏ!
5. **Bước tối ưu 2 — Quy hoạch động bitmask chính xác (`EXACT_DP`) khi số hộ còn lại `m ≤ 16`**:
   - Số giao dịch tối thiểu = `m − k`, với `k` là số tập con rời nhau có tổng bằng `0` lớn nhất:
     ```text
     sum[mask] = Σ net[i] (i ∈ mask)
     dp[0] = 0
     dp[mask] = max_{i ∈ mask} dp[mask \ {i}] + (sum[mask] == 0 ? 1 : 0)
     ```
   - Truy vết các tiền tố đạt tổng `0` để tách thành `k` nhóm độc lập; trong mỗi nhóm ghép tham lam `chủ nợ lớn nhất ↔ người nợ lớn nhất` → đúng `|nhóm| − 1` giao dịch.
6. **Dự phòng `m > 16`**: ghép tham lam toàn cục (`GREEDY`, luôn `≤ m − 1` giao dịch), trả `algorithm = "GREEDY"`.
7. **Giải thích minh bạch trên UI**: khi khoản nợ chéo được rút gọn (ví dụ *Chi chuyển cho An* dù Chi trả ít hơn An ứng khách sạn), thẻ giao dịch có dòng giải thích ngắn *“Đã gộp hộ gia đình & rút gọn nợ chéo cho cả nhóm — bấm để xem chi tiết từng khoản”*.

### 1.6 Ví dụ chuẩn (Golden Test)

Nhóm 5 người, 3 hộ gia đình: **An** (`1.0`), **Bình** (`1.0`), **Chi** (`1.0`), **Bà Năm** (người đi cùng, `0.5` do nhóm chọn, trả thay bởi **Chi**), **Bé Tí** (người đi cùng, `0.5`, trả thay bởi **An**). Tổng suất cả nhóm = `4.0`.

| # | Khoản chi | Người trả | Cách chia | An | Bình | Chi | Bà Năm | Bé Tí |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Khách sạn 3.000.000 | An | Theo suất (cả nhóm) | 750.000 | 750.000 | 750.000 | 375.000 | 375.000 |
| 2 | Hải sản 1.700.000: Lẩu 1.400.000 (cả nhóm) + Bia 300.000 (An, Bình) | Bình | Theo món | 500.000 | 500.000 | 350.000 | 175.000 | 175.000 |
| 3 | Thuốc cho bà 600.000 | Chi | Theo suất (chỉ Bà Năm) | 0 | 0 | 0 | 600.000 | 0 |
| 4 | Xe Grab 400.000 | Chi | Theo suất (cả nhóm) | 100.000 | 100.000 | 100.000 | 50.000 | 50.000 |
| 5 | Quà lưu niệm riêng 500.000 | Bình | **Chi riêng (`PERSONAL`)** | — | — | — | — | — |
| | **Phần phải chịu** | | | 1.350.000 | 1.350.000 | 1.200.000 | 1.200.000 | 600.000 |
| | **Đã trả cho nhóm** | | | 3.000.000 | 1.700.000 | 1.000.000 | 0 | 0 |
| | **Số dư từng người** | | | **+1.650.000** | **+350.000** | **−200.000** | **−1.200.000** | **−600.000** |

- **Gom theo hộ**:
  - Hộ **An** (An + Bé Tí): `+1.650.000 − 600.000 = +1.050.000 đ`
  - Hộ **Bình**: `+350.000 đ`
  - Hộ **Chi** (Chi + Bà Năm): `−200.000 − 1.200.000 = −1.400.000 đ`
- **Kế hoạch hòa sổ tối ưu: chỉ 2 lần chuyển** (giảm từ 9 khoản nợ cặp / 4 lần nếu không gom hộ):
  1. **Chi → An: 1.050.000 đ**
  2. **Chi → Bình: 350.000 đ**
- Màn hình của Bà Năm / Bé Tí hiển thị rõ: *“Đã gộp cùng Chi / An — không cần chuyển tiền”*.

### 1.7 Luồng trải nghiệm người dùng (UX Flows)

**A. Mở sổ chi tiêu từ chuyến đi**
- Trên `/trips/[tripId]` (`TripDetailScreen`) và ngăn kéo `/ai-planner` (`TripDetailPanel`): thêm ô/tab **“Chi tiêu”** (`TripExpensesPanel`) hiển thị ngay badge tóm tắt của hộ mình (*“+1,05tr”*, *“−1,4tr”*, hoặc *“Đã hòa”*).

**B. Chế độ thường (nhanh cho người trẻ / trưởng nhóm)**
- Bấm **“+ Thêm khoản chi”** → nhập tiêu đề, số tiền (có chip gợi ý `.000`), danh mục, người trả (mặc định: tôi) → chọn 1 trong 3 cách chia → xem trước phần chia từng người (gọi `POST .../expenses/preview` debounce 400 ms) → **Lưu**.

**C. Chế độ dễ dùng (Thiết kế riêng cho người lớn tuổi)** — bật bằng 1 nút to ngay đầu panel, tự lưu theo thiết bị:
1. **Màn hình chính chống bấm nhầm**:
   - Đầu trang chỉ có **1 thẻ chữ lớn (≥ 20px)** nói rõ trạng thái bằng câu tự nhiên (*“Bác đang gộp thanh toán cùng Chi — bác không cần chuyển tiền”* hoặc *“Gia đình mình còn phải trả 1.400.000 đ”*).
   - **1 nút hành động lớn** duy nhất: **“+ Ghi khoản tiền mới”** (cao ≥ 52px).
   - Danh sách khoản chi viết thành câu dễ đọc (*“Thứ Hai · Bình trả 1.700.000 đ tiền Hải sản”*). **Không đặt nút Sửa/Xóa ngoài danh sách** để các bác vuốt xem thoải mái không sợ chạm nhầm xóa mất sổ.
2. **Ghi khoản mới chỉ 4 bước đơn giản**:
   - Bước 1 **“Ai trả tiền?”** → lưới ảnh/tên to, mặc định chọn sẵn mình.
   - Bước 2 **“Bao nhiêu tiền?”** → ô số lớn tự chèn dấu chấm phân cách + **chip chạm nhanh đuôi nghìn** (gõ `170` → hiện ngay nút to **`170.000 đ`** và **`1.700.000 đ`**) + dòng **đọc thành chữ tiếng Việt** bên dưới (*“một triệu bảy trăm nghìn đồng”*).
   - Bước 3 **“Chia cho ai?”** → mặc định chọn sẵn cả đoàn; chạm vào tên để bỏ bớt nếu cần (ẩn mọi cài đặt phức tạp).
   - Bước 4 **“Kiểm tra & Lưu”** → tóm tắt bằng 1 câu to rõ → bấm **Lưu** → hiện thanh **Hoàn tác trong 10 giây** nếu lỡ nhập nhầm.

**D. Đưa tiền mặt ứng trước & Hòa sổ cuối chuyến**
- Trong chuyến đi: bác lớn tuổi đưa tiền mặt cho con cháu cầm chi → bấm **“Ghi đã đưa / chuyển tiền”** (`POST /settlements`) → số dư tự trừ ngay.
- Cuối chuyến: mở mục **“Hòa sổ”** → người chuyển bấm *“Tôi đã chuyển”* (`PENDING_CONFIRMATION`) → người nhận bấm *“Đã nhận”* (`CONFIRMED`). Nếu chính người nhận bấm ghi *“Đã nhận”* thì xác nhận ngay 1 bước.
- Bấm **“Sao chép gửi Zalo”**: tạo bản tin văn bản gọn đẹp theo từng gia đình để dán vào nhóm chat Zalo cho cả người không mở app cùng kiểm tra.

### 1.8 Gợi ý thông minh (Deterministic, không gọi AI)

- **Gợi ý đuôi `.000` & cảnh báo nhập lố**: nhập số tiền > 3 lần mức trung bình của chuyến (khi đã có ≥ 3 khoản) hoặc ≥ 50.000.000 đ → hiện hộp nhắc nhẹ *“Số tiền khá lớn (17.000.000 đ — mười bảy triệu đồng), bạn kiểm tra lại số 0 nhé”*.
- **Cảnh báo ghi trùng**: cùng người trả + cùng số tiền trong vòng 2 phút → nhắc *“Khoản này giống khoản vừa ghi lúc nãy, bạn vẫn muốn lưu thêm chứ?”*.
- **Gợi ý suất**: khi thêm `GUEST` chọn nhóm `CHILD` → hiện chip gợi ý *“Đặt 0,5 suất?”* (mặc định vẫn là `1`, người dùng bấm mới đổi).

### 1.9 Phạm vi triển khai

| MVP (Phase 1–3) | v1.1 (Phase 4) | Ngoài phạm vi |
| --- | --- | --- |
| Người đi cùng + gộp hộ; 3 cách chia (`SHARES`, `EXACT`, `ITEMIZED`); chi riêng `PERSONAL`; preview từ server; số dư & sao kê từng hộ; hòa sổ tối ưu (tách cặp + DP) + làm tròn theo loại tiền; ghi ứng tiền/chuyển khoản + xác nhận; sao chép gửi Zalo; SSE realtime; Web (chế độ thường + chế độ dễ dùng trên `TripDetailScreen` & `TripDetailPanel`); i18n `vi`/`en`; ghi audit log backend | Chốt sổ (`locked`); xem lịch sử chỉnh sửa trên UI; chế độ không rút gọn (`DIRECT`); nhiều người cùng trả 1 hóa đơn; so sánh với `Trip.budgetAmount` | Giữ tiền / chuyển tiền thật / PayOS P2P; nhiều đồng tiền trong cùng 1 chuyến (MVP cố định 1 đồng tiền theo `Trip.budgetCurrency` hoặc `VND`); xuất Excel. Quét hóa đơn bằng AI & mã VietQR tách sang Phase 6 (cần duyệt riêng) |

### 1.10 Acceptance Criteria (MVP)

- [ ] **AC-1**: `Σ share_minor == amount_minor` trên mọi khoản chi (kiểm chứng bằng property test ngẫu nhiên ≥ 10.000 ca cho cả 3 cách chia, bao gồm `ITEMIZED` có cả `FEE` và `DISCOUNT`).
- [ ] **AC-2**: `Σ net_exact_minor == 0` và `Σ net_rounded_minor == 0`; golden test §1.6 ra đúng số dư từng người/hộ và đúng **2 giao dịch** khi gom hộ (4 giao dịch khi không gom hộ).
- [ ] **AC-3**: Với `m ≤ 16` hộ sau bước tách cặp, số giao dịch bằng nghiệm tối ưu tuyệt đối (đối chiếu brute-force trên `m ≤ 8`), luôn `≤ n − 1`, deterministic 100%, và thanh toán theo gợi ý làm tròn hội tụ về `0` sau đúng số bước gợi ý (0 vòng lặp chuyển tiền lẻ).
- [ ] **AC-4**: Làm tròn hòa sổ tự nhận đúng bậc theo tiền tệ (`VND` = `1000`, `USD`/`EUR` = `1`); mỗi hộ lệch `< transfer_rounding_minor` và sao kê hiển thị rõ phần làm tròn.
- [ ] **AC-5**: Khoản `PERSONAL` tuyệt đối không xuất hiện trong danh sách, chi tiết (`404`), tổng chi nhóm, số dư, SSE, hay audit của bất kỳ thành viên nào khác.
- [ ] **AC-6**: `EXACT`/`ITEMIZED` lệch tổng → `422 EXPENSE_SPLIT_MISMATCH` kèm `differenceMinor`; `DISCOUNT >= Σ ITEM + Σ FEE` hoặc `Σ ITEM == 0` → `422 EXPENSE_INVALID_INPUT`.
- [ ] **AC-7**: Người ngoài trip (hoặc đã bị xóa khỏi trip mà không còn công nợ) gọi bất kỳ API sổ chi tiêu → `404 TRIP_NOT_FOUND`; ID của trip khác → `404`.
- [ ] **AC-8**: Sửa/xóa đồng thời cùng khoản chi → `409 EXPENSE_VERSION_CONFLICT`; gửi lặp cùng `clientRequestId` → trả kết quả cũ, không nhân đôi khoản chi/thanh toán.
- [ ] **AC-9**: Khi thành viên tự rời trip (`leaveTrip`): nếu hộ của họ còn số dư chưa hòa hoặc giao dịch chờ xác nhận → chặn mềm `409 MEMBER_HAS_UNSETTLED_BALANCE`; nếu đã hòa (`0 đ`) → đánh dấu `LEFT` (hoặc dọn nếu chưa từng phát sinh). Khi chủ chuyến xóa thành viên (`removeMember`): đánh dấu `LEFT` giữ nguyên lịch sử & gom hộ cho khoản cũ, cấm gán khoản mới cho người `LEFT`, và cho phép `OWNER` ghi/xác nhận tất toán thay cho hộ `LEFT` để sổ nhóm không bao giờ bị kẹt. Trip `ARCHIVED` vẫn xem sổ và ghi thanh toán hòa sổ được.
- [ ] **AC-10**: Tích hợp `TripExpensesPanel` trên cả `/trips/[tripId]` (`TripDetailScreen`) và `/ai-planner` (`TripDetailPanel`), gỡ tab giả ở `trip-sharing-workspace.tsx`. Chế độ dễ dùng đạt chữ cơ sở ≥ 18px, nút chạm ≥ 48×48px, tương phản WCAG AA, ≤ 4 bước, có chip `.000`, đọc số thành chữ tiếng Việt và Hoàn tác 10 giây.
- [ ] **AC-11**: Không rò rỉ stack trace / SQL / message thô ra UI ([ERROR_HANDLING_AND_LOGGING_STANDARDS.md](../ERROR_HANDLING_AND_LOGGING_STANDARDS.md)); đầy đủ khóa dịch `vi`/`en` trong namespace `trip` ([I18N_STANDARDS.md](../I18N_STANDARDS.md)).

---

## 2. Architecture & Service Boundaries

### 2.1 Data Flow

```text
[Web: TripDetailScreen & TripDetailPanel / Mobile]
        │  REST (/api/trips/{tripId}/expense-*)
        ▼
[services/api-gateway :8080]  (route /api/trips/** sẵn có — không sửa Gateway)
        │
        ▼
[services/trip-service]
  └── package fu.tripsense.tripservice.expense
        ├── domain/ (Java thuần, 0 phụ thuộc Spring/JPA):
        │     Money, LargestRemainderAllocator, SplitCalculator,
        │     BalanceCalculator, SettlementOptimizer
        ├── service/ExpenseLedgerService (@Transactional, authz, idempotency, audit)
        └── repository/ -> Trip PostgreSQL (các bảng trip_expense_*)
        │
        └── SSE sau commit -> CollaborationRealtime (event "trip-expense", không tăng Trip.aggregateRevision)
```

### 2.2 Phân định trách nhiệm & Lý do thiết kế

| Thành phần | Trách nhiệm | Giao tiếp |
| --- | --- | --- |
| `apps/web/tripsense` | Hiển thị `TripExpensesPanel` (chế độ thường + chế độ dễ dùng); **không tự chia tiền ở client**, dùng `/expenses/preview` từ server | REST + SSE qua Gateway |
| `services/api-gateway` | Xác thực JWT, chuyển tiếp `/api/trips/**` | Spring Cloud Gateway (không đổi) |
| `services/trip-service` | Sở hữu trọn vẹn sổ chi tiêu, gắn với vòng đời `Trip` & `TripMember` | REST đồng bộ + SSE nội bộ |
| `services/user-service` | Cung cấp tên/avatar của `MEMBER` thông qua luồng hydrate thành viên trip sẵn có trên web; `trip-service` chỉ lưu `user_id` (UUID) | Không phát sinh gọi chéo mới |

- **Vì sao đặt trong `trip-service`**: Khoản chi sống hoàn toàn trong phạm vi một `Trip` và kiểm tra quyền dựa trực tiếp trên `Trip`/`TripMember` (đồng bộ cả khi `leaveTrip`/`removeMember`). Tách microservice mới cho tính năng này sẽ vi phạm nguyên tắc ưu tiên service hiện có của `AGENTS.md` và làm phát sinh gọi mạng chéo ở mọi thao tác.
- **Vì sao phát SSE kiểu tạm thời (như `publishEngagementAfterCommit`) thay vì `CollaborationChangeService`**: `CollaborationChangeService` khóa dòng `trips` và tăng `Trip.aggregateRevision`, khiến client lịch trình phải tải lại toàn bộ lịch trình mỗi khi có người nhập 1 bát phở. Dùng `trip_expense_ledgers.revision` riêng + sự kiện SSE nhẹ `trip-expense` tách rời hoàn toàn khóa của sổ chi tiêu khỏi lịch trình.
- **Không dùng Kafka ở MVP**: Chưa có service thứ hai nào tiêu thụ sự kiện chi tiêu.

### 2.3 Kiểm tra Architecture Guardrails

- [x] Mọi request từ client đi qua API Gateway.
- [x] Dữ liệu nằm riêng trong PostgreSQL của `trip-service`; không truy cập chéo DB khác.
- [x] Không có quan hệ JPA chéo service (`user_id` chỉ là `UUID`).
- [x] Toàn bộ phép tính tiền, làm tròn, tối ưu giao dịch là thuật toán tất định (deterministic), kiểm thử tự động được; không dùng AI quyết định số tiền.

---

## 3. API & Event Contracts

Base path: `/api/trips/{tripId}` · Yêu cầu `Bearer JWT` (lấy `currentUserProvider.userId()`) · Response bọc trong `ApiResponse<T>` chuẩn của `trip-service`.

### 3.1 REST Endpoints (14 endpoints)

| Method | Path | Quyền | Mô tả |
| --- | --- | --- | --- |
| `GET` | `/expense-ledger` | Member | **Gói gọn màn hình chính trong 1 request**: cài đặt sổ, danh sách participants, số dư từng hộ, kế hoạch hòa sổ tối ưu, giao dịch chờ xác nhận, `revision` |
| `POST` | `/expense-participants` | Active Member¹ | Thêm người đi cùng (`GUEST`), mặc định `settleVia` = người gọi |
| `PATCH` | `/expense-participants/{id}` | OWNER · người quản lý GUEST · chính MEMBER đó (chỉ đổi `settleVia`) | Cập nhật tên, nhóm tuổi, `defaultWeight`, `settleViaParticipantId` |
| `DELETE` | `/expense-participants/{id}` | OWNER · người quản lý GUEST | Xóa `GUEST` nếu chưa tham gia khoản chi/thanh toán nào; ngược lại trả `409 PARTICIPANT_IN_USE` |
| `POST` | `/expenses/preview` | Active Member | Tính thử phần chia & giải thích từng dòng, **không ghi DB** |
| `POST` | `/expenses` | Active Member | Tạo khoản chi (idempotent theo `clientRequestId`) |
| `GET` | `/expenses?cursor=&limit=&category=&participantId=` | Member | Danh sách khoản `GROUP` + khoản `PERSONAL` của chính người gọi |
| `GET` | `/expenses/{id}` | Member (`PERSONAL`: chỉ người tạo) | Xem chi tiết khoản chi + bảng giải thích cách tính |
| `PATCH` | `/expenses/{id}` | Người tạo hoặc OWNER (`PERSONAL`: chỉ người tạo) | Chỉnh sửa khoản chi (bắt buộc gửi `version`) |
| `DELETE` | `/expenses/{id}?version=` | Người tạo hoặc OWNER (`PERSONAL`: chỉ người tạo) | Xóa mềm khoản chi (dùng cho cả nút Hoàn tác 10s) |
| `GET` | `/expense-participants/{id}/statement` | Member | Sao kê chi tiết *“Vì sao hộ này có số dư như vậy?”* |
| `POST` | `/settlements` | Thành viên thuộc hộ chuyển/nhận, hoặc OWNER (khi 1 phía là `LEFT`) | Ghi nhận đã chuyển khoản / đưa tiền mặt (chỉ giữa các **đại diện hộ**) |
| `POST` | `/settlements/{id}/confirm` | Đại diện hộ nhận (hoặc OWNER nếu hộ nhận đã `LEFT`) | Xác nhận đã nhận tiền |
| `POST` | `/settlements/{id}/reject` · `/cancel` | `reject`: hộ nhận · `cancel`: người ghi khi còn `PENDING_CONFIRMATION` | Từ chối hoặc hủy ghi nhận |

¹ **Active Member** = thành viên hiện tại của chuyến đi (`OWNER`, `EDITOR`, `VIEWER`) khi chuyến đi chưa `ARCHIVED`. Khi chuyến đi ở trạng thái `ARCHIVED`, sổ tự chuyển sang chỉ-đọc với khoản chi (`editable = false`) nhưng **vẫn cho phép ghi & xác nhận `settlements`** để nhóm hoàn tất hòa sổ sau chuyến đi.

### 3.2 Request & Response DTOs

```json
// POST /api/trips/{tripId}/expenses  (dùng chung body cho POST /expenses/preview; preview không bắt buộc clientRequestId)
{
  "clientRequestId": "0b6f2c1e-6a3d-4c1e-9a55-2f1d8e7c9a10",
  "title": "Hải sản tối thứ Hai",
  "category": "FOOD",                      // FOOD | LODGING | TRANSPORT | TICKET | SHOPPING | OTHER
  "amountMinor": 1700000,
  "spentAt": "2026-12-14T19:30:00+07:00",
  "visibility": "GROUP",                   // GROUP | PERSONAL
  "payerParticipantId": "p-binh",
  "splitMethod": "ITEMIZED",               // SHARES | EXACT | ITEMIZED
  "shares": [],                            // Dùng khi SHARES: [{participantId, weight?}] | EXACT: [{participantId, amountMinor}]
  "items": [
    {
      "kind": "ITEM",
      "label": "Lẩu hải sản",
      "amountMinor": 1400000,
      "shares": [
        { "participantId": "p-an" }, { "participantId": "p-binh" }, { "participantId": "p-chi" },
        { "participantId": "p-nam" }, { "participantId": "p-ti" }
      ]
    },
    {
      "kind": "ITEM",
      "label": "Bia",
      "amountMinor": 300000,
      "shares": [
        { "participantId": "p-an", "weight": "1" },
        { "participantId": "p-binh", "weight": "1" }
      ]
    }
  ],
  "note": null
}
```

```json
// Response: ExpenseDto (201 Created / 200 OK; khi preview thì id = null, version = null)
{
  "id": "uuid",
  "version": 0,
  "title": "Hải sản tối thứ Hai",
  "category": "FOOD",
  "amountMinor": 1700000,
  "currency": "VND",
  "spentAt": "2026-12-14T19:30:00Z",
  "visibility": "GROUP",
  "splitMethod": "ITEMIZED",
  "payerParticipantId": "p-binh",
  "createdByUserId": "uuid",
  "shares": [
    {
      "participantId": "p-an",
      "shareMinor": 500000,
      "roundingAdjustmentMinor": 0,
      "explanation": [
        { "label": "Lẩu hải sản", "weight": "1", "totalWeight": "4", "amountMinor": 350000 },
        { "label": "Bia", "weight": "1", "totalWeight": "2", "amountMinor": 150000 }
      ]
    }
  ]
}
```

```json
// Response: GET /api/trips/{tripId}/expense-ledger
{
  "revision": 12,
  "currency": "VND",
  "currencyScale": 0,
  "transferRoundingMinor": 1000,
  "editable": true,
  "totalGroupSpentMinor": 5700000,
  "participants": [
    {
      "id": "p-nam",
      "kind": "GUEST",
      "userId": null,
      "displayName": "Bà Năm",
      "ageGroup": "SENIOR",
      "defaultWeight": "0.5",
      "settleViaParticipantId": "p-chi",
      "managedByUserId": "u-chi",
      "status": "ACTIVE"
    }
  ],
  "households": [
    {
      "representativeParticipantId": "p-chi",
      "memberParticipantIds": ["p-chi", "p-nam"],
      "paidMinor": 1000000,
      "owedMinor": 2400000,
      "sentConfirmedMinor": 0,
      "receivedConfirmedMinor": 0,
      "pendingNetMinor": 0,
      "netExactMinor": -1400000,
      "netRoundedMinor": -1400000,
      "roundingDeltaMinor": 0
    }
  ],
  "plan": {
    "algorithm": "EXACT_DP",               // EXACT_DP | GREEDY
    "transfers": [
      { "fromParticipantId": "p-chi", "toParticipantId": "p-an",   "amountMinor": 1050000 },
      { "fromParticipantId": "p-chi", "toParticipantId": "p-binh", "amountMinor": 350000 }
    ]
  },
  "pendingSettlements": [],
  "me": {
    "participantId": "p-chi",
    "representativeParticipantId": "p-chi",
    "householdNetRoundedMinor": -1400000
  }
}
```

**Bảng mã lỗi chuẩn** (Frontend ánh xạ mã lỗi sang chuỗi i18n `trip.expenses.errors.*`, không hiển thị message kỹ thuật từ server):
- `404`: `TRIP_NOT_FOUND`, `EXPENSE_NOT_FOUND`, `PARTICIPANT_NOT_FOUND`, `SETTLEMENT_NOT_FOUND`
- `422`: `EXPENSE_SPLIT_MISMATCH` (kèm metadata `differenceMinor`), `EXPENSE_INVALID_INPUT`
- `409`: `EXPENSE_VERSION_CONFLICT`, `LEDGER_READ_ONLY`, `PARTICIPANT_IN_USE`, `MEMBER_HAS_UNSETTLED_BALANCE`
- `403`: `EXPENSE_FORBIDDEN` (chỉ trả khi người gọi đã là thành viên trip nhưng sửa tài nguyên không thuộc quyền)

### 3.3 Realtime SSE Event

Phát qua `CollaborationRealtime` (tên SSE event: `trip-expense`, fan-out qua Redis Pub/Sub giống `ENGAGEMENT_PREFIX` để chạy đúng khi scale nhiều instance `trip-service`):

```json
{
  "eventId": "uuid",
  "type": "EXPENSE_LEDGER_CHANGED",
  "tripId": "uuid",
  "ledgerRevision": 13,
  "actorUserId": "uuid"
}
```
- Không đính kèm tiêu đề hay số tiền vào payload SSE. Client nhận sự kiện có `ledgerRevision > localRevision` thì invalidate React Query của sổ.
- Mọi thao tác trên khoản `PERSONAL` **không** phát SSE.

---

## 4. Data Model & Migrations

### 4.1 Schema SQL (Flyway `V20261213190000__create_trip_expense_ledger.sql`)

```sql
CREATE TABLE IF NOT EXISTS trip_expense_ledgers (
    trip_id                  UUID PRIMARY KEY REFERENCES trips(id) ON DELETE CASCADE,
    currency                 VARCHAR(3)  NOT NULL,
    transfer_rounding_minor  BIGINT      NOT NULL CHECK (transfer_rounding_minor >= 1),
    revision                 BIGINT      NOT NULL DEFAULT 0,
    locked_at                TIMESTAMPTZ NULL,           -- dự phòng v1.1 (chốt sổ)
    created_at               TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS trip_expense_participants (
    id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id                   UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    kind                      VARCHAR(8)   NOT NULL,
    user_id                   UUID         NULL,
    display_name              VARCHAR(80)  NULL,
    age_group                 VARCHAR(8)   NULL,
    default_weight            NUMERIC(6,3) NOT NULL DEFAULT 1.000,
    settle_via_participant_id UUID         NULL REFERENCES trip_expense_participants(id),
    managed_by_user_id        UUID         NULL,
    status                    VARCHAR(8)   NOT NULL DEFAULT 'ACTIVE',
    sort_order                INT          NOT NULL,
    created_at                TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at                TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_part_kind CHECK (
        (kind = 'MEMBER' AND user_id IS NOT NULL) OR
        (kind = 'GUEST'  AND user_id IS NULL AND display_name IS NOT NULL
                         AND managed_by_user_id IS NOT NULL AND settle_via_participant_id IS NOT NULL)
    ),
    CONSTRAINT chk_part_status CHECK (status IN ('ACTIVE', 'LEFT')),
    CONSTRAINT chk_part_age_group CHECK (age_group IS NULL OR age_group IN ('ADULT', 'CHILD', 'SENIOR')),
    CONSTRAINT chk_part_weight CHECK (default_weight > 0 AND default_weight <= 100),
    CONSTRAINT chk_part_not_self CHECK (settle_via_participant_id IS NULL OR settle_via_participant_id <> id)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_part_trip_user
    ON trip_expense_participants(trip_id, user_id) WHERE user_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_part_trip ON trip_expense_participants(trip_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_part_settle_via
    ON trip_expense_participants(settle_via_participant_id) WHERE settle_via_participant_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS trip_expenses (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id              UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    created_by_user_id   UUID         NOT NULL,
    client_request_id    UUID         NOT NULL,
    payer_participant_id UUID         NOT NULL REFERENCES trip_expense_participants(id),
    title                VARCHAR(120) NOT NULL,
    category             VARCHAR(16)  NOT NULL,
    amount_minor         BIGINT       NOT NULL,
    currency             CHAR(3)      NOT NULL,
    spent_at             TIMESTAMPTZ  NOT NULL,
    visibility           VARCHAR(8)   NOT NULL,
    split_method         VARCHAR(10)  NOT NULL,
    note                 VARCHAR(500) NULL,
    version              BIGINT       NOT NULL DEFAULT 0,
    deleted_at           TIMESTAMPTZ  NULL,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_exp_amount CHECK (amount_minor > 0 AND amount_minor <= 1000000000000),
    CONSTRAINT chk_exp_visibility CHECK (visibility IN ('GROUP', 'PERSONAL')),
    CONSTRAINT chk_exp_method CHECK (split_method IN ('SHARES', 'EXACT', 'ITEMIZED')),
    CONSTRAINT chk_exp_category CHECK (category IN ('FOOD', 'LODGING', 'TRANSPORT', 'TICKET', 'SHOPPING', 'OTHER')),
    CONSTRAINT uq_exp_idem UNIQUE (trip_id, created_by_user_id, client_request_id)
);
CREATE INDEX IF NOT EXISTS idx_exp_trip_group
    ON trip_expenses(trip_id, spent_at DESC) WHERE deleted_at IS NULL AND visibility = 'GROUP';
CREATE INDEX IF NOT EXISTS idx_exp_trip_personal
    ON trip_expenses(trip_id, created_by_user_id, spent_at DESC) WHERE deleted_at IS NULL AND visibility = 'PERSONAL';
CREATE INDEX IF NOT EXISTS idx_exp_payer ON trip_expenses(payer_participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_items (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_id   UUID NOT NULL REFERENCES trip_expenses(id) ON DELETE CASCADE,
    kind         VARCHAR(8)   NOT NULL,
    label        VARCHAR(120) NOT NULL,
    amount_minor BIGINT       NOT NULL CHECK (amount_minor >= 0),
    sort_order   INT          NOT NULL,
    CONSTRAINT chk_item_kind CHECK (kind IN ('ITEM', 'FEE', 'DISCOUNT'))
);
CREATE INDEX IF NOT EXISTS idx_item_expense ON trip_expense_items(expense_id, sort_order);

CREATE TABLE IF NOT EXISTS trip_expense_item_shares (
    item_id        UUID NOT NULL REFERENCES trip_expense_items(id) ON DELETE CASCADE,
    participant_id UUID NOT NULL REFERENCES trip_expense_participants(id),
    weight         NUMERIC(6,3) NOT NULL CHECK (weight > 0 AND weight <= 100),
    item_share_minor BIGINT     NOT NULL CHECK (item_share_minor >= 0),
    PRIMARY KEY (item_id, participant_id)
);
CREATE INDEX IF NOT EXISTS idx_item_share_participant ON trip_expense_item_shares(participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_shares (
    expense_id                UUID NOT NULL REFERENCES trip_expenses(id) ON DELETE CASCADE,
    participant_id            UUID NOT NULL REFERENCES trip_expense_participants(id),
    weight                    NUMERIC(6,3) NULL,
    share_minor               BIGINT NOT NULL CHECK (share_minor >= 0),
    rounding_adjustment_minor BIGINT NOT NULL DEFAULT 0,
    PRIMARY KEY (expense_id, participant_id)
);
CREATE INDEX IF NOT EXISTS idx_share_participant ON trip_expense_shares(participant_id);

CREATE TABLE IF NOT EXISTS trip_settlements (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    client_request_id   UUID NOT NULL,
    from_participant_id UUID NOT NULL REFERENCES trip_expense_participants(id),
    to_participant_id   UUID NOT NULL REFERENCES trip_expense_participants(id),
    amount_minor        BIGINT NOT NULL CHECK (amount_minor > 0 AND amount_minor <= 1000000000000),
    status              VARCHAR(24) NOT NULL,
    note                VARCHAR(300) NULL,
    recorded_by_user_id UUID NOT NULL,
    resolved_by_user_id UUID NULL,
    resolved_at         TIMESTAMPTZ NULL,
    version             BIGINT NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_settle_status CHECK (status IN ('PENDING_CONFIRMATION', 'CONFIRMED', 'REJECTED', 'CANCELLED')),
    CONSTRAINT chk_settle_diff CHECK (from_participant_id <> to_participant_id),
    CONSTRAINT uq_settle_idem UNIQUE (trip_id, recorded_by_user_id, client_request_id)
);
CREATE INDEX IF NOT EXISTS idx_settle_trip ON trip_settlements(trip_id, status);
CREATE INDEX IF NOT EXISTS idx_settle_from ON trip_settlements(from_participant_id);
CREATE INDEX IF NOT EXISTS idx_settle_to ON trip_settlements(to_participant_id);

CREATE TABLE IF NOT EXISTS trip_expense_audit_events (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id       UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    actor_user_id UUID NOT NULL,
    action        VARCHAR(32) NOT NULL,
    entity_type   VARCHAR(16) NOT NULL,
    entity_id     UUID NOT NULL,
    personal      BOOLEAN NOT NULL DEFAULT FALSE,
    diff          JSONB NULL,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_trip ON trip_expense_audit_events(trip_id, created_at DESC);
```

### 4.2 Bất biến tầng Persistence & Concurrency

- **Khởi tạo sổ không bị race condition (500)**: Khi mở sổ lần đầu hoặc có thành viên mới vào trip, dùng `INSERT INTO trip_expense_ledgers ... ON CONFLICT (trip_id) DO NOTHING` và `INSERT INTO trip_expense_participants ... ON CONFLICT (trip_id, user_id) WHERE user_id IS NOT NULL DO UPDATE SET status = 'ACTIVE'` để 2 request song song không bao giờ đụng lỗi trùng khóa.
- **Khóa tuần tự nhẹ ở mức sổ**: Chỉ các thao tác **ghi** (`POST`/`PATCH`/`DELETE`) mới `SELECT ... FOR UPDATE` dòng `trip_expense_ledgers` và tăng `revision = revision + 1`. Thao tác `GET` không giữ khóa.
- **Tính tổng chính xác, không dính khoản đã xóa mềm**: Mọi câu truy vấn tính `paidMinor` và `owedMinor` trên `trip_expenses` / `trip_expense_shares` **bắt buộc lọc `e.deleted_at IS NULL AND e.visibility = 'GROUP'`**.
- **Ràng buộc cùng chuyến đi & hộ 1 cấp**: Mọi `participant_id` tham gia khoản chi/thanh toán phải có `trip_id` khớp với URL; khoản chi mới chỉ được gán cho participant `ACTIVE`; `settle_via` chỉ trỏ tới `MEMBER` có `settle_via_participant_id IS NULL` trong cùng trip.
- **Đồng bộ khi rời/xóa thành viên (`TripCollaborationServiceImpl`)**:
  - `leaveTrip`: kiểm tra số dư hộ; nếu `netExactMinor != 0` hoặc còn giao dịch `PENDING_CONFIRMATION` → ném `409 MEMBER_HAS_UNSETTLED_BALANCE`. Nếu bằng 0 → chuyển participant sang `LEFT` (hoặc xóa nếu chưa được tham chiếu).
  - `removeMember`: chuyển participant (và các `GUEST` do họ quản lý) sang `LEFT`, giữ nguyên liên kết hộ cho dữ liệu lịch sử để số dư cả đoàn vẫn cân bằng `Σ net = 0`.
- **Chiến lược Migration / Rollback**: Toàn bộ là bảng mới (`CREATE TABLE IF NOT EXISTS`), không chạm bảng hiện hữu, zero-downtime. Tắt nhanh bằng cờ cấu hình `tripsense.expenses.enabled=false` nếu cần.

---

## 5. Security & Trust Boundaries

| Mảng rủi ro | Biện pháp bảo vệ |
| --- | --- |
| **Authentication** | Xác thực JWT tại API Gateway; `trip-service` đọc định danh từ `CurrentUserProvider.userId()`, tuyệt đối không tin `userId` từ body/query. |
| **Authorization & Anti-IDOR** | Mọi endpoint kiểm tra quyền thành viên trên `tripId` trước tiên; không phải thành viên → trả `404 TRIP_NOT_FOUND` (chống dò UUID). Mọi thao tác trên `expenseId`, `participantId`, `settlementId` đều query kèm `AND trip_id = :tripId`. |
| **Thu hồi quyền sau khi bị xóa khỏi trip** | Thành viên đã bị xóa (`removeMember` → `LEFT`) bị thu hồi hoàn toàn quyền truy cập trip (`404`), không đọc được các khoản chi mới của nhóm; `OWNER` có quyền ghi/xác nhận tất toán cho hộ `LEFT` để hoàn tất sổ. |
| **Cô lập khoản Chi riêng (`PERSONAL`)** | Lọc cứng tại tầng Repository (`visibility = 'GROUP' OR created_by_user_id = :currentUserId`); người khác truy cập theo ID → `404`; không phát SSE; audit đánh dấu `personal = true`. |
| **Chống giả mạo xác nhận tiền** | Chỉ đại diện hộ nhận tiền (hoặc `OWNER` khi hộ nhận là `LEFT`) mới gọi được `/confirm`. Người chuyển không thể tự xác nhận hộ người nhận. |
| **Ghi khoản chi với người trả là người khác** | Cho phép (nhu cầu thực tế khi 1 người cầm điện thoại nhập giúp cả bàn ăn), nhưng luôn lưu và hiển thị rõ `createdByUserId` (*“Ghi bởi …”*) kèm lịch sử audit. |
| **Validation & Chống tràn số** | Bean Validation (`@NotBlank`, `@Size`, tiêu đề ≤ 120, ghi chú ≤ 500, `amountMinor` ∈ `[1, 10^12]`, `weight` ∈ `(0, 100]`, tối đa 50 người & 100 dòng món/khoản, tối đa 2.000 khoản/trip). Nhân chia tỷ lệ dùng `BigInteger` / `Math.multiplyExact`. |
| **Zero-Leak Logging & Privacy** | Không log tiêu đề khoản chi hay số tiền gắn tên người ở mức INFO; không thu thập số tài khoản ngân hàng ở MVP; UI lọc lỗi qua `getSafeErrorMessage`. |

---

## 6. Devil's Advocate & Technical Trade-offs

| Vấn đề / Phản biện | Giải pháp & Đánh đổi |
| --- | --- |
| **“Rút gọn nợ chéo làm người lớn tuổi thấy lạ (sao tôi phải chuyển cho An trong khi Bình trả bữa ăn?)”** | Gom theo hộ gia đình trước giúp các bác không phải tự chuyển; trên màn hình của con cháu có dòng giải thích rõ *“Đã gộp & rút gọn từ N khoản để cả nhóm chỉ cần chuyển 2 lần”* kèm bảng sao kê từng khoản để ai muốn kiểm đều đối chiếu được ngay. (Chế độ không rút gọn `DIRECT` để ở v1.1 nếu thực sự có nhu cầu). |
| **“Làm tròn 1.000 đ nhỡ gây vòng lặp chuyển tiền lẻ hoặc sai với USD?”** | Đã giải quyết triệt để ở §1.4.3: bậc làm tròn phụ thuộc loại tiền (`VND` = 1.000, `USD` = 1 cent) và dùng phép chia Euclid `floorDiv`/`floorMod` giữ tính bất biến modulo qua mọi giao dịch bội số 1.000 đ → hội tụ về 0 sau đúng 1 lượt hòa sổ. |
| **“Sửa khoản chi cũ sau khi đã có người chuyển khoản hòa sổ thì sao?”** | Giao dịch `CONFIRMED` là bút toán thật đã xảy ra nên giữ nguyên; số dư tự tính lại theo khoản chi mới và chỉ gợi ý chuyển phần chênh lệch phát sinh thêm (ví dụ *“An chuyển lại Chi 50.000 đ”*). |
| **“Tại sao không tính chia tiền ngay trên trình duyệt cho nhanh?”** | Tính tiền bằng JS dễ lệch 1 đ làm tròn giữa Web, Mobile và Backend. Server tính qua `/expenses/preview` (chỉ vài ms) đảm bảo 1 nguồn sự thật duy nhất; ở Chế độ dễ dùng chỉ gọi đúng 1 lần ở bước xác nhận. |
| **Phương án đã loại bỏ** | **(1)** Tạo `expense-service` riêng: tốn vận hành và gọi chéo kiểm tra `TripMember` liên tục. **(2)** Lưu cột số dư cộng dồn trong DB: dễ lệch khi sửa/xóa đồng thời, trong khi `SUM` trên < 2.000 dòng có index chỉ mất ~1–2 ms. **(3)** Dùng AI tính chia tiền: không tất định, có thể sai số học. |

---

## 7. Phased Implementation Tasks & Verification

### Phase 1: Pure Calculation Engine (`services/trip-service`, không DB/Spring)
- [x] Task 1.1: Hiện thực `Money`, `CurrencyRoundingPolicy` (`VND` → 1000, mặc định theo `Currency.getDefaultFractionDigits`), `LargestRemainderAllocator` (xoay vòng seed cho khoản chi, Euclidean `floorDiv`/`floorMod` cho làm tròn hộ).
- [x] Task 1.2: Hiện thực `SplitCalculator` (`SHARES`, `EXACT`, `ITEMIZED` gộp `FEE − DISCOUNT`), `BalanceCalculator`, `SettlementOptimizer` (tách cặp đối xứng + bitmask DP `m ≤ 16` + fallback `GREEDY`).
- [x] Task 1.3: Unit tests (golden test §1.6, các biên làm tròn, lỗi lệch tổng) + Property-based tests (≥ 10.000 ca ngẫu nhiên kiểm chứng AC-1..AC-4, bao gồm test hội tụ không lặp sau khi chuyển tiền làm tròn).

### Phase 2: Database, REST API, Collaboration Hooks & SSE
- [x] Task 2.1: Viết migration Flyway `V20261213190000__create_trip_expense_ledger.sql`, JPA entities & repositories.
- [x] Task 2.2: Hiện thực `ExpenseLedgerService`, tích hợp kiểm tra/cập nhật participant `LEFT` vào `TripCollaborationServiceImpl` (`leaveTrip` / `removeMember`), thêm REST controllers & mã lỗi chuẩn.
- [x] Task 2.3: Mở rộng `CollaborationRealtime` phát sự kiện nhẹ `trip-expense` qua Redis Pub/Sub sau commit.
- [x] Task 2.4: Viết Unit/MockMvc tests kiểm chứng AC-5..AC-9 (`ExpenseLedgerServiceTest`, `ExpenseLedgerControllerTest`). *(Lưu ý: Testcontainers PostgreSQL `RealInfrastructureTest` chưa chạy do máy chưa bật Docker).*

### Phase 3: Web Frontend (`apps/web/tripsense`)
- [x] Task 3.1: Tạo `src/features/trip-expenses/` (API client, React Query hooks, SSE invalidation, bộ ánh xạ mã lỗi an toàn + khóa i18n `trip.expenses.*` đầy đủ `vi`/`en`).
- [x] Task 3.2: Xây dựng `TripExpensesPanel` (Chế độ thường: danh sách khoản chi, form 3 cách chia có preview, quản lý người đi cùng/gộp hộ, bảng hòa sổ, sao kê từng hộ, nút *Sao chép gửi Zalo*) và gắn vào cả `TripDetailScreen` (`/trips/[tripId]`) lẫn `TripDetailPanel` (`/ai-planner`); dọn nút tab giả ở `trip-sharing-workspace.tsx`.
- [x] Task 3.3: Xây dựng **Chế độ dễ dùng cho người lớn tuổi** (màn chính chống bấm nhầm, wizard 4 bước chữ ≥ 18px, chip gợi ý `.000`, hàm `formatVndInWords` đọc số tiếng Việt chuẩn có unit test, thanh Hoàn tác 10s, `aria-live`).
- [x] Task 3.4: Vitest cho `formatVndInWords`, `resolveExpenseErrorMessage`, `TripExpensesPanel` & `SeniorExpenseView`; chạy `i18n:check`, `type-check`, `eslint`, `npm run build` đều PASS.

### Phase 4–6 (Sau MVP)
- **Phase 4 (v1.1)**: Chốt sổ, xem lịch sử chỉnh sửa trên UI, chế độ `DIRECT`, nhiều người trả 1 khoản, đối chiếu ngân sách `Trip.budgetAmount`.
- **Phase 5 (Mobile)**: Màn hình chi tiêu trên `apps/mobile/tripsense` dùng chung API, tự bật Chế độ dễ dùng khi cỡ chữ hệ điều hành lớn.
- **Phase 6 (Tùy chọn, cần plan/approval riêng)**: Quét hóa đơn bằng `ai-service` sinh bản nháp `ITEMIZED`; tạo mã VietQR khi hòa sổ.

### Verification Commands
```powershell
# Backend
cd services/trip-service; ./mvnw clean test

# Frontend
cd apps/web/tripsense; npm run i18n:check; npm run type-check; npx eslint src/features/trip-expenses src/features/trip-management; npx vitest run src/features/trip-expenses
```

---

## 8. Câu hỏi ngắn cần bạn chốt trước khi code

1. **Trải nghiệm cho người lớn tuổi** như bản này gồm 4 lớp: *(a)* không cần tài khoản — con cháu thêm làm “Người đi cùng” và gộp hộ trả thay, *(b)* Chế độ dễ dùng chữ to + chống bấm nhầm + chip `.000` + đọc số bằng chữ, *(c)* ghi nhận đưa tiền mặt ứng trước, *(d)* sao chép tóm tắt gửi Zalo. Đã đúng và đủ ý bạn chưa?
2. **Suất mặc định**: giữ **`1` suất cho tất cả** và chỉ hiện gợi ý (ví dụ chip *“0,5 suất?”* khi thêm trẻ em) — đồng ý?
3. **Làm tròn khi hòa sổ**: với VNĐ làm tròn chẵn **1.000 đ** (phần lẻ < 1.000 đ vẫn ghi rõ trong sao kê), hay bạn muốn giữ chính xác tới từng 1 đ?
4. **Quyền ghi khoản chi**: cho phép mọi thành viên trong chuyến đi (kể cả `VIEWER`) ghi khoản chi của nhóm — đồng ý?
5. **Thứ tự làm giao diện**: làm **Web** trước (Phase 3) rồi **Mobile** (Phase 5), hay bạn muốn ưu tiên Mobile lên trước?

---

## Human Approval Gate

```text
STATUS: APPROVED
```
> Người duyệt đã phê duyệt triển khai MVP (Phase 1–3) vào 2026-12-13.
