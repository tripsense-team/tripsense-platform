# Ngân sách, thảo luận chi tiêu và chốt chia bill — Specification & Implementation Plan

`STATUS: IMPLEMENTING`

Follow-up trong phạm vi đã duyệt: phản hồi “chốt sổ không thấy chia tiền” được xác định từ dữ liệu local: các sổ đang khóa đều chỉ có 1 participant và 1 người có phần chia. Web bổ sung phần chia theo người đại diện/hộ (đã trả, phần phải chịu, còn trả/nhận) vào xác nhận chốt, báo cáo snapshot và trạng thái đã chốt; tự mở báo cáo sau chốt. Có hướng dẫn mời thành viên/thêm người đi cùng, sửa “Chia cho” và mở lại sổ khi cần. Giải thích riêng khi nhiều người gộp vào một hộ. Không tự thêm người hoặc sửa số tiền của người dùng; không đổi API, schema hay quy tắc tính.

Kiểm chứng follow-up: 755 tests web đạt (thêm 4 regression cases: 1 người, chia 3 người, gộp cùng hộ, tự mở báo cáo sau chốt). Browser 3 tab lưu HTTP 201, báo cáo tự mở với dòng 110.000đ đã trả/phải chịu và 0đ còn chuyển, hướng dẫn một người hiển thị đúng; reopen vẫn hoạt động. Dữ liệu browser dùng trip thử riêng. Architecture/database/security review: chỉ render contract hiện có qua component dùng chung, không thay đổi quyền hay persistence; báo cáo dùng số tiền/currency/scale của snapshot. PR review: không có phát hiện BLOCKER/HIGH trong thay đổi này.

Follow-up đã qua i18n parity/sorting, TypeScript, lint (0 errors, 397 warnings toàn repo) và production build. Web dev tại localhost:3000 đã phục vụ UI mới; không cần thay image backend vì không có thay đổi server ở follow-up.

- **Human approval**: Người dùng duyệt toàn bộ phương án bằng “ok” ngày 2026-12-13; gồm bình luận chung và từng khoản.
- **Approved review fixes**: Người dùng yêu cầu sửa các phát hiện của review PR #156 và bỏ sao chép Zalo. Phạm vi sửa gồm bảo toàn các dòng share khi PATCH khoản chi, cho rời trip khi hộ đã hòa số dư sau làm tròn và không còn pending, tải trang khoản chi tiếp theo, xóa nút/helper/export/locale/test riêng của bản sao chép Zalo ở cả chế độ thường và dễ dùng. Đây là thay đổi đã được duyệt trực tiếp; không đổi service ownership, schema hay API. Thêm regression test PostgreSQL cho PATCH và test hook/UI cho phân trang; giữ test quyền và pending settlement.

- **Created Date**: 2026-12-13
- **Owner Service**: `services/trip-service` (package `expense` hiện có).
- **Affected Components**: `apps/web/tripsense`, `services/trip-service`; Gateway giữ route `/api/trips/**`; `user-service` chỉ cấp hồ sơ hiển thị qua API hiện có.
- **Related**: [MVP chia chi tiêu](./trip-expense-splitting.md), [bình luận lịch trình](./itinerary-item-comments-and-reactions.md), [kiến trúc](../architecture/tripsense-architecture.md), [ranh giới service](../architecture/service-boundaries.md), [quy trình](../workflows/multi-agent-feature-workflow.md).
- **Scope authority**: Yêu cầu mới mở rộng phần ngân sách/chốt sổ vốn được để ở Phase 4 của MVP, thêm bình luận riêng tư của nhóm. Phê duyệt MVP cũ không đồng nghĩa đã phê duyệt phần mở rộng này.
- **Target PR Boundaries**: 0 — xác minh lỗi request Pending; 1 — ngân sách; 2 — bình luận; 3 — chốt sổ/chia bill và kiểm thử toàn luồng.

## 1. Goal & Requirements

### 1.1 Hiện trạng đã kiểm tra

| Có trong mã nguồn | Còn thiếu |
| --- | --- |
| `Trip.budgetAmount` là số tiền đơn vị chính `NUMERIC(14,2)`; `budgetCurrency` là mã tiền | So sánh ngân sách với tổng chi thực tế |
| Sổ chi tiêu có tổng `GROUP`, chi `PERSONAL`, người đi cùng, gom hộ, chia theo suất/số cụ thể/theo món | Cảnh báo gần hết/vượt ngân sách; dự báo trước khi lưu |
| `ExpenseLedgerService`, `ExpenseLedgerController`, `TripExpensesPanel` dùng chung ở trang trip và ngăn AI planner | Bình luận về sổ/khoản chi |
| Sổ có `locked_at`; ghi/nhận thanh toán được phép khi đã khóa hoặc trip đã archive | API chốt/mở lại và báo cáo chốt có lịch sử |
| Thuật toán hòa sổ và các API `/settlements` đã có | Bước chốt cuối chuyến rõ ràng trên UI |

`TripStatus` hiện chỉ có `DRAFT`, `CONFIRMED`, `CANCELLED`, `ARCHIVED`; `displayStatus=COMPLETED` được suy ra theo ngày. Kế hoạch này thêm vòng đời **sổ chi tiêu**, không thêm `TripStatus.COMPLETED`, không tự archive trip hoặc tự đóng sổ lúc hết ngày.

Điều tra ngày 2026-12-13: ảnh người dùng cho thấy nhiều request, gồm lưu `expenses`, cùng `Pending`; health qua Gateway/web vẫn nhanh, DB không có session chờ khóa và chưa có khoản chi. Nghi vấn giới hạn kết nối HTTP do nhiều SSE cần được xác nhận bằng Timing/network trace. Không coi đây là lỗi thuật toán đã được xác nhận hoặc đã sửa. Các kiểm thử frontend hiện có: 10/10 đạt; chưa chứng minh luồng lưu thật hoạt động trong tình huống treo.

### 1.2 Luồng người dùng và quyết định đề xuất

1. Mở **Chi tiêu**: thấy ngân sách cả nhóm, đã chi, còn lại/vượt, thanh tiến độ và trạng thái sổ.
2. Thêm/sửa khoản: bản xem trước server hiển thị tổng chi mới và cảnh báo nếu sắp hết/vượt ngân sách. Vẫn cho lưu sau khi người dùng xem cảnh báo; không chặn chi thực tế chỉ vì vượt kế hoạch.
3. Thành viên trao đổi ngay bên khoản chi; mục **Thảo luận chi tiêu** cho ghi chú chung như thống nhất cách chia hoặc nhắc bổ sung hóa đơn.
4. Trong chuyến đi vẫn xem công nợ tạm tính, ghi tiền ứng/đã đưa và xác nhận như MVP.
5. Cuối chuyến, OWNER bấm **Chốt chi tiêu & chia bill**, xem tổng chi, so ngân sách, cách gom hộ/làm tròn và các chuyển khoản gợi ý; xác nhận chốt.
6. Sổ khóa việc thêm/sửa/xóa khoản chi và thay đổi cách gom hộ. Nhóm tiếp tục bình luận, ghi đã chuyển và xác nhận đã nhận; danh sách còn phải trả tự cập nhật.
7. Khi tất cả số dư làm tròn bằng 0 và không còn thanh toán chờ xác nhận, hiển thị **Đã hòa sổ**. Đây là ghi nhận nội bộ, không chuyển tiền thật.
8. Có khoản bỏ sót: OWNER mở lại sổ, nhập lý do, bổ sung rồi chốt một phiên bản mới. Các thanh toán đã xác nhận luôn được giữ lại để tính phần chênh lệch.

**Bình luận**: cả cấp sổ và từng khoản, theo phương án đã được người dùng duyệt.

### 1.3 Quy tắc ngân sách

- Ngân sách lấy từ `Trip.budgetAmount`, hiểu là **tổng ngân sách nhóm**, không nhân với số người. Dùng cùng tiền tệ với ledger.
- `GROUP` còn hiệu lực cộng vào `spentMinor`; loại `PERSONAL`, khoản đã xóa, đề xuất AI chưa lưu, đơn đặt dịch vụ chưa thành khoản chi, tiền ứng/thanh toán hòa sổ. Không đếm hai lần một hóa đơn và giao dịch trả nợ.
- Chuyển ngân sách sang đơn vị nhỏ nhất bằng `BigDecimal.movePointRight(scale).longValueExact()`. Không dùng float, không âm thầm làm tròn tiền thập phân không hợp lệ; budget vượt giới hạn kiểu tiền hoặc lệch precision trả lỗi validation khi chỉnh ngân sách.
- Budget null hoặc <= 0: `UNSET`, hiện “Chưa đặt ngân sách”, không chia cho 0. Không suy ra ngân sách bằng 0 nghĩa là nhóm không được chi.
- Tiền tệ khác ledger: `CURRENCY_MISMATCH`, không tính phần trăm và không tự quy đổi. Không cho đổi đơn vị tiền của sổ đã phát sinh khoản chi/thanh toán; cần lỗi `409 LEDGER_CURRENCY_LOCKED` ở đường cập nhật trip hiện có.
- Trạng thái: `<80% NORMAL`; `80%.. <100% NEAR_LIMIT`; `100% AT_LIMIT`; `>100% OVER_BUDGET`. Mốc 80% cố định ở phiên bản này, có mô tả rõ trong UI.
- `remainingMinor = budgetMinor - spentMinor`; `overrunMinor = max(-remainingMinor,0)`. Tính `usedBasisPoints=floor(spentMinor*10000/budgetMinor)` bằng `BigInteger`, serialize dạng chuỗi thập phân để tránh overflow cả Java/JS. Thanh tiến độ kẹp 0–100%, chữ phần trăm/số vượt vẫn hiển thị đầy đủ, dùng định dạng decimal không float.
- Ví dụ budget 3.000.000đ: chi 2.400.000đ cảnh báo gần hết; 3.000.000đ báo đã dùng hết; 3.110.000đ báo vượt 110.000đ. Xóa/sửa khoản phải giảm tổng và hạ cảnh báo đúng.
- Khi sửa, dự báo `projected = actual - oldGroupAmount + newGroupAmount`; server kiểm tra quyền và version của khoản cũ. Không tính thêm nguyên khoản cũ một lần nữa.
- Cảnh báo inline tại thanh ngân sách và form; không toast lặp khi preview, reconnect, đổi tab hoặc mọi lần refetch. Các thành viên đang xem cập nhật qua SSE hiện có; chưa thêm push/email.
- Sau chốt, budget dùng cho báo cáo cuối được chụp lại; chặn đổi budget trong `PATCH /api/trips/{tripId}` đến khi OWNER mở lại sổ.

### 1.4 Bình luận và quyền

- Thành viên hiện tại (`OWNER`, `EDITOR`, `VIEWER`) được đọc/gửi; nội dung text thuần sau trim dài 1–1000 ký tự. Hiển thị tên/avatar theo API hồ sơ hiện có, không lộ email hay dùng UUID làm tên.
- Tác giả được sửa/xóa bình luận của mình; OWNER được xóa để kiểm duyệt, không sửa lời người khác. Sửa/xóa phải kiểm tra version.
- Bình luận sổ là thread phẳng; bình luận khoản là thread phẳng theo `expenseId`; chưa có reply nhiều tầng, emoji, ảnh hóa đơn, mention/push hoặc trạng thái tranh chấp chính thức.
- Không cho bình luận nhóm trên khoản `PERSONAL`; toàn bộ endpoint con trả 404 cho tài nguyên không thể xem. Không đưa bình luận chi tiêu lên bài chia sẻ công khai.
- Khoản GROUP đã có lịch sử bình luận không được chuyển sang PERSONAL (`409 EXPENSE_HAS_SHARED_COMMENTS`); tránh biến một thảo luận nhóm thành dữ liệu riêng khó xác định quyền. Người dùng có thể tạo khoản riêng mới và xóa khoản nhóm theo quyền hiện có.
- Xóa khoản GROUP: giữ lịch sử bình luận ở thread chỉ đọc có nhãn “Khoản chi đã xóa”; không khôi phục khoản và không cộng tiền vào tổng.
- Sau chốt vẫn cho thảo luận; sau `ARCHIVED` chỉ đọc, còn các API thanh toán giữ hành vi MVP. Người đã rời/bị xóa khỏi trip không được tiếp tục đọc thread.

### 1.5 Chốt sổ, mở lại và tính chia bill

- OWNER là quyền tài chính để chốt/mở lại; vai trò EDITOR không tự được chốt. Cho chốt sớm khi nhóm kết thúc sớm, có xác nhận rõ, không phụ thuộc tác vụ cron.
- Không tự đổi ngày, trạng thái hay lưu trữ toàn bộ trip khi chốt sổ. Nhãn hành động nói rõ đây là chốt **chi tiêu**, không đánh dấu đã trả tiền.
- Chặn chốt khi có settlement `PENDING_CONFIRMATION` bằng `409 LEDGER_PENDING_SETTLEMENTS`; yêu cầu xử lý xác nhận/từ chối/hủy trước để có số liệu cuối rõ ràng.
- Chốt 0 khoản vẫn hợp lệ: tổng 0, không gợi ý chuyển tiền. Nhóm 1 người không sinh giao dịch tự chuyển.
- Chụp báo cáo bất biến: ngân sách, tổng GROUP, currency/scale, hệ số làm tròn, số dư từng hộ, thuật toán và kế hoạch tại thời điểm chốt. Không chụp chi riêng hay nội dung bình luận.
- Kế hoạch ban đầu trong báo cáo không thay đổi. API overview trả riêng công nợ/kế hoạch **còn lại hiện tại** tính cả thanh toán phát sinh sau chốt, để không yêu cầu chuyển lại lần hai.
- `OPEN`: `locked_at=null`; `FINALIZED`: đã chốt và còn nợ hoặc giao dịch chờ; `SETTLED`: đã chốt, mọi household `netRoundedMinor=0`, không còn pending. OPEN có số dư 0 vẫn chỉ là “Tạm cân bằng”, chưa phải chốt cuối.
- Giữ invariant tiền/làm tròn/gom hộ của MVP; “Đã hòa sổ” dùng số làm tròn, sao kê vẫn thể hiện chênh lệch làm tròn chứ không khẳng định số dư chính xác đã bằng 0.
- Khi đã khóa: không đổi suất/gom hộ/xóa participant có lịch sử. Member mới vào trip có thể xem, nhận participant số dư 0 nhưng không bị thêm vào phần chia cũ; không tự chạy lại snapshot. Quy tắc rời/xóa thành viên còn nợ của MVP giữ nguyên.
- Mở lại yêu cầu `expectedRevision` và lý do 1–300 ký tự, chỉ khi trip chưa archive; đánh dấu báo cáo trước đã được thay thế trong UI, không xóa snapshot hay thanh toán CONFIRMED. Chốt lại tạo bản mới.

### 1.6 Acceptance criteria

- [x] AC-1: Ví dụ 3.000.000đ tại các mốc 0/79.99/80/100/>100% đúng; không có budget, khác tiền tệ, số lớn và precision không hợp lệ xử lý rõ.
- [x] AC-2: Preview thêm/sửa/xóa và đổi GROUP/PERSONAL không đếm đôi; PERSONAL/thanh toán/đơn đặt chưa ghi chi không ảnh hưởng budget nhóm.
- [x] AC-3: Thành viên bình luận đúng phạm vi; tác giả sửa/xóa, OWNER kiểm duyệt; chống IDOR, XSS và lộ dữ liệu PERSONAL ở API, count, snapshot, SSE.
- [x] AC-4: Chốt dưới concurrency không bỏ sót khoản đã commit hoặc chứa khoản chưa commit; request lặp không tạo 2 snapshot; revision cũ trả 409.
- [x] AC-5: Chốt khóa mọi đường ghi chi tiêu/quy tắc gom hộ/budget, kể cả API trực tiếp. Reopen có audit; thanh toán đã xác nhận không mất.
- [x] AC-6: Sau chốt, ghi/xác nhận thanh toán làm giảm số dư và kế hoạch còn lại; không tự đánh dấu đã trả; SETTLED đúng với pending và quy tắc làm tròn.
- [x] AC-7: Cùng một UX ở `/trips/[tripId]` và ngăn trip `/ai-planner`; EN/VI, dễ dùng/mobile web, bàn phím và trạng thái loading/error đầy đủ.
- [ ] AC-8: Multi-tab/SSE không làm thao tác Lưu chờ vô hạn; retry không tạo trùng khoản. Phải có bằng chứng Network trước/sau; unit test mock không thay thế kiểm chứng này.

## 2. Architecture & Service Boundaries

`Web -> Gateway /api/trips/** -> trip-service.expense -> Trip PostgreSQL`; sau commit dùng `CollaborationRealtime` và Redis Pub/Sub hiện có.

- Không tạo microservice hoặc bảng chung mới giữa các service. `user-service` chỉ được gọi qua contract batch hồ sơ; hỏng hồ sơ không được chặn lưu/bình luận/chốt tiền.
- Dùng lại domain engine cho chia bill; backend tính cả budget actual và projected. Web chỉ định dạng số và render trạng thái backend.
- Không thêm Kafka khi chưa có service tiêu thụ mới; Redis/SSE chỉ thông báo refetch, DB là nguồn sự thật. Không thêm endpoint SSE mới cho bình luận/budget.
- Tất cả thao tác thay đổi budget/currency, GROUP expense, gom hộ, chốt/mở lại tuân thứ tự khóa **Trip -> Ledger -> Expense/Participant**; mở rộng lock guard vào đường cập nhật trip, đồng bộ member cần thiết. Đọc lại quyền dưới khóa khi ghi; không gọi dịch vụ mạng trong đoạn khóa.
- Ledger financial revision tăng với mutation ảnh hưởng tổng/công nợ/budget/chốt; bình luận có version/event riêng, không tăng financial revision và không gây conflict chốt chỉ vì có người chat.

## 3. API & Event Contracts

Tất cả đường dưới bắt đầu bằng `/api/trips/{tripId}`, dùng JWT và envelope `ApiResponse`/`ErrorResponse` sẵn có.

| Method / path | Quyền, request | Kết quả |
| --- | --- | --- |
| `GET /expense-ledger` (mở rộng additive) | Thành viên có quyền đọc | Thêm `budget`, `ledgerState`, `currentFinalization`, `generalCommentCount`; giữ nguyên trường cũ |
| `POST /expenses/preview` (mở rộng additive) | Request thêm mới như MVP | `ExpenseDto` thêm `budgetImpact` chỉ ở preview |
| `POST /expenses/{expenseId}/preview` (mới) | Quyền sửa khoản, body UpsertExpenseRequest với `version` | Dự báo thay thế khoản cũ, không ghi DB; budgetImpact áp dụng version đã kiểm tra |
| `GET /expense-ledger/comments?cursor=&limit=20` | Thành viên | Trang thread chung; limit tối đa 50 |
| `POST /expense-ledger/comments` | Thành viên; `{clientRequestId,content}` | 201 CommentDto; retry cùng clientRequestId/content trả cùng bản ghi |
| `GET /expenses/{expenseId}/comments?cursor=&limit=20` | Thành viên, GROUP | Trang thread khoản; khoản soft-deleted chỉ đọc |
| `POST /expenses/{expenseId}/comments` | Thành viên, GROUP còn hiệu lực; `{clientRequestId,content}` | 201 CommentDto |
| `PATCH /expense-comments/{commentId}` | Tác giả; `{version,content}` | 200 CommentDto; version cũ 409 |
| `DELETE /expense-comments/{commentId}?version=` | Tác giả/OWNER | 204; tombstone, không gửi lại nội dung đã xóa |
| `POST /expense-ledger/finalizations` | OWNER; `{clientRequestId,expectedRevision}` | 201 FinalizationDto; request lặp cùng payload trả 200 cùng snapshot |
| `GET /expense-ledger/finalizations?cursor=&limit=20` | Thành viên | Metadata lịch sử chốt, không tải mọi snapshot |
| `GET /expense-ledger/finalizations/{finalizationId}` | Thành viên | Snapshot theo trip, cờ current/superseded |
| `POST /expense-ledger/reopen` | OWNER; `{expectedRevision,reason}` | 200 overview mới, audit mở lại; revision cũ 409 |
| `PATCH /api/trips/{tripId}` (đường hiện có) | Quyền chỉnh trip hiện có | Guard budget khi locked, guard đổi currency khi đã có dữ liệu tiền; phát event sau commit |

DTO budget:

```ts
type BudgetSummary = {
  currency: string; budgetMinor: number | null; spentMinor: number;
  remainingMinor: number | null; overrunMinor: number | null;
  usedBasisPoints: string | null; // Chuỗi số nguyên; ví dụ '8000' = 80%.
  status: 'UNSET' | 'NORMAL' | 'NEAR_LIMIT' | 'AT_LIMIT' | 'OVER_BUDGET' | 'CURRENCY_MISMATCH';
};
type BudgetImpact = { current: BudgetSummary; projected: BudgetSummary; ledgerRevision: number };
type CommentDto = {
  id: string; expenseId: string | null;
  author: { userId: string; displayName: string; avatarUrl: string | null };
  content: string | null; version: number; deleted: boolean;
  createdAt: string; editedAt: string | null;
  canEdit: boolean; canDelete: boolean;
};
```

`FinalizationDto`: `{id,tripId,revision,createdAt,createdByUserId,isCurrent,budget,totalGroupSpentMinor,currency,currencyScale,transferRoundingMinor,households,plan}`. `households`/`plan` dùng cấu trúc MVP; không trả transfers history công khai hoặc nội dung PERSONAL. `currentFinalization` trong overview chỉ metadata, lazy-load báo cáo.

Cursor comment mã hóa `(createdAt,id)`, thứ tự ổn định tăng dần để đọc hội thoại; trả `{items,nextCursor}`. List expenses thêm `commentCount` theo batch, không query riêng mỗi card. Bình luận soft-deleted có tombstone, không tính badge còn hiệu lực.

Lỗi mới: `409 LEDGER_VERSION_CONFLICT`, `LEDGER_ALREADY_FINALIZED`, `LEDGER_PENDING_SETTLEMENTS`, `LEDGER_BUDGET_LOCKED`, `LEDGER_CURRENCY_LOCKED`, `COMMENT_VERSION_CONFLICT`, `EXPENSE_HAS_SHARED_COMMENTS`, `IDEMPOTENCY_KEY_REUSED`; `422 COMMENT_INVALID_INPUT`, `BUDGET_INVALID_PRECISION`; quyền OWNER sai trả 403, tài nguyên sai trip/không có quyền đọc trả 404. Giữ `LEDGER_READ_ONLY`/các mã MVP.

Event `trip-expense` hiện có giữ payload cũ cho financial changes; thêm trường optional `reason` (`BUDGET_CHANGED|LEDGER_FINALIZED|LEDGER_REOPENED`). Bình luận dùng event **cùng stream** `trip-expense-comment`:

```json
{"eventId":"uuid","type":"COMMENT_CHANGED","tripId":"uuid","expenseId":null,"commentId":"uuid","action":"CREATED","occurredAt":"ISO-8601"}
```

`action=CREATED|UPDATED|DELETED`; không truyền nội dung, tên, email, số tiền hay dữ liệu PERSONAL. Nhận event chỉ invalidate count/thread liên quan; reconnect refetch cả overview và thread đang mở. Event mất không làm mất bình luận đã lưu.

## 4. Data Model & Migrations

Chỉ thêm migration mới sau `V20261213190000__create_trip_expense_ledger.sql`, tên dự kiến `V20261213230000__add_expense_comments_and_finalizations.sql` (xác nhận không trùng khi implement). Không sửa migration đã chạy.

```sql
ALTER TABLE trip_expenses ADD CONSTRAINT uq_trip_expenses_trip_id UNIQUE (trip_id, id);

CREATE TABLE trip_expense_comments (
  id UUID PRIMARY KEY, trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  expense_id UUID NULL, author_user_id UUID NOT NULL,
  client_request_id UUID NOT NULL, request_hash VARCHAR(64) NOT NULL,
  content VARCHAR(1000) NULL, version BIGINT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), edited_at TIMESTAMPTZ NULL,
  deleted_at TIMESTAMPTZ NULL, deleted_by_user_id UUID NULL,
  FOREIGN KEY (trip_id, expense_id) REFERENCES trip_expenses(trip_id, id),
  UNIQUE (trip_id, author_user_id, client_request_id),
  CHECK ((deleted_at IS NULL AND content IS NOT NULL AND char_length(btrim(content)) BETWEEN 1 AND 1000)
      OR (deleted_at IS NOT NULL AND content IS NULL))
);
CREATE INDEX idx_expense_comments_thread
  ON trip_expense_comments(trip_id, expense_id, created_at, id);
CREATE INDEX idx_expense_comments_count
  ON trip_expense_comments(trip_id, expense_id) WHERE deleted_at IS NULL;

CREATE TABLE trip_expense_finalizations (
  id UUID PRIMARY KEY, trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  client_request_id UUID NOT NULL, request_hash VARCHAR(64) NOT NULL,
  revision BIGINT NOT NULL, created_by_user_id UUID NOT NULL,
  snapshot_version SMALLINT NOT NULL DEFAULT 1,
  snapshot JSONB NOT NULL CHECK (jsonb_typeof(snapshot) = 'object'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (trip_id, id), UNIQUE (trip_id, client_request_id)
);
CREATE INDEX idx_expense_finalizations_history
  ON trip_expense_finalizations(trip_id, created_at DESC, id DESC);

ALTER TABLE trip_expense_ledgers ADD COLUMN current_finalization_id UUID NULL;
ALTER TABLE trip_expense_ledgers ADD CONSTRAINT fk_ledger_finalization
  FOREIGN KEY (trip_id, current_finalization_id)
  REFERENCES trip_expense_finalizations(trip_id, id);
```

- FK comments cho phép `expense_id=NULL` ở thread chung, nhưng binding phải kiểm tra parent trong service. Khóa unique composite ngăn tham chiếu khoản chi của trip khác.
- PostgreSQL CHECK chặn content NULL khi chưa deleted một cách tường minh (`content IS NOT NULL`), vì SQL CHECK cho UNKNOWN đi qua. Dùng migration test cho null/blank/1001 ký tự; không chỉ dựa Bean Validation.
- Budget dùng cột trip hiện có, không tạo một nguồn budget thứ hai. Snapshot JSONB là lịch sử theo schema version; không dùng JSONB để lưu số dư hiện tại cộng dồn.
- Audit dùng `trip_expense_audit_events` hiện có: `COMMENT_CREATED/UPDATED/DELETED`, `LEDGER_FINALIZED`, `LEDGER_REOPENED`, `BUDGET_CHANGED`; không ghi body bình luận, token hay nội dung chi riêng trong audit nhóm. Reopen lưu lý do/actor/revision/finalizationId, không sửa snapshot.
- Finalize trong một transaction: khóa theo thứ tự, kiểm tra OWNER/current revision/pending, tính từ GROUP, lưu snapshot, set current id/locked_at, bump revision, audit; event chỉ sau commit. Retry tra receipt và hash trước revision conflict; cùng key payload khác trả 409.
- Rollback vận hành: tắt UI/API mở rộng, giữ cột/bảng và dữ liệu. Không tự drop hoặc mở khóa sổ đã chốt. Không restore image MVP cũ để chạy ghi lên sổ đã chốt vì đường đổi budget cũ chưa có guard; phải giữ backend có guard hoặc bật chế độ chỉ đọc.

## 5. Security & Trust Boundaries

- Mọi API qua Gateway; trip-service vẫn xác thực principal/membership/ownership. Kiểm tra toàn bộ chuỗi `tripId -> expenseId/commentId/finalizationId`, không tin author/owner/client totals.
- Bình luận chỉ plain text, render React text; không `dangerouslySetInnerHTML`/markdown raw. Nội dung giới hạn, cursor/limit validation; không dùng comment làm prompt AI.
- Thiết kế giới hạn ghi bình luận ở trip-service bằng Redis hiện có: tối đa 10 lần ghi/60s theo user+trip, gồm create/update; 429 + Retry-After. Không để rate-limit chặn quyền xóa hoặc thao tác tài chính; endpoint list tối đa 50.
- User/guest không có tài khoản không tự comment; thành viên có tài khoản gửi với danh tính của mình, không mạo danh người đi cùng.
- Snapshot/report/comment không xuất hiện trong API chia sẻ công khai của social-service. Không có cross-service DB access/JPA relation.
- Không gọi API hồ sơ trong transaction giữ khóa tiền. Batch hydrate sau khi lấy dữ liệu; fallback tên an toàn, không hiện email/UUID làm nhãn.
- UI dùng `apiClient`, mapper mã lỗi và [zero-leak standards](../ERROR_HANDLING_AND_LOGGING_STANDARDS.md), [i18n](../I18N_STANDARDS.md), [UX feedback](../UX_FEEDBACK_GUIDELINES.md). Khóa dịch domain `trip.expenses.*`, thao tác chung dùng `common.*`.

## 6. Devil's Advocate & Trade-offs

| Rủi ro | Quyết định / đánh đổi |
| --- | --- |
| Lưu bill vẫn treo như ảnh hiện tại | Phase 0 kiểm chứng Queueing/Stalled so với Waiting, số SSE và request POST; cần sửa nguyên nhân đã xác nhận trước nghiệm thu mở rộng. Không thêm stream riêng làm nặng thêm vấn đề |
| Hai người lưu bill đồng thời lúc OWNER chốt | Cùng ledger lock và guard mọi đường ghi; tất cả commit trước chốt được tính, ghi đến sau trả 409 giữ form |
| Budget thay đổi đúng lúc chốt | Trip lock chung và guard ở PATCH hiện có; báo cáo chụp đúng budget trong transaction, không đọc giá trị stale từ client |
| Comment khiến revision đổi liên tục | Comment có version/event riêng; không tăng revision tài chính |
| Đã trả tiền rồi mới bổ sung hóa đơn | Reopen giữ giao dịch CONFIRMED, chốt bản mới và tính phần còn thiếu; không xóa sổ cũ |
| Đổi tiền tệ tạo sai nợ | Khóa đổi currency sau khi có khoản chi/thanh toán, không quy đổi ngầm |
| Sửa visibility làm lộ thread | GROUP có lịch sử comment không chuyển sang PERSONAL; quyền parent áp dụng ở mọi read/write/count |
| Vì sao không dùng social-service hoặc chat chung? | Đây là dữ liệu tài chính riêng theo trip/expense; trip-service giữ quyền, FK và transaction đơn giản. Chat hiện có không thay thế liên kết từng khoản |
| Vì sao không tự đóng lúc hết ngày? | Ngày đi có thể đổi, hóa đơn bổ sung muộn và người dùng chưa đối chiếu; OWNER chốt rõ ràng |
| Snapshot chia bill vs số dư cập nhật | Lưu bản chốt bất biến và trả thêm kế hoạch còn lại; không ghi đè chứng cứ chốt mỗi lần người khác thanh toán |

## 7. Phased Implementation Tasks & Verification

### Phase 0 — Điều kiện nghiệm thu luồng lưu thật

- [ ] Xác nhận nguyên nhân Pending bằng Network Timing/trace ở 1 tab và >=3 tab đã đăng nhập; phân biệt nghẽn kết nối trình duyệt, request preview bị abort, và server thực sự chậm.
- [ ] Nếu SSE là nguyên nhân: dùng chung subscription cho cùng endpoint trong tab và ngắt subscription không cần thiết ở tab ẩn; chỉ mở lại khi visible, refetch để resync. Áp dụng hẹp vào các subscriber đã xác nhận, không tạo SSE mới. Có test lifecycle/auth logout/ref-count/reconnect; giải pháp nhiều tab vẫn phải kiểm tra thực tế.
- [x] Timeout hữu hạn cho các mutation và giữ clientRequestId qua retry của cùng thao tác lưu. Khi kết quả không xác định, đối soát bằng idempotency trước retry; không đổi request ID chỉ vì network lỗi. Không gắn timeout ngắn của mutation vào SSE hoặc luồng AI.
- [x] Chứng minh preview/lưu qua Gateway thành công và refresh vẫn giữ đúng một khoản; không tuyên bố hoàn tất chỉ dựa health 200 hoặc 401.

### Phase 1 — Budget

- [x] Pure BudgetCalculator + precision/overflow/status tests; mở rộng overview/create preview, thêm edit preview.
- [x] Guard cập nhật budget/currency dùng khóa nhất quán, phát event sau commit.
- [x] Thanh budget và preview cảnh báo dùng chung ở cả hai màn; không reset form khi dữ liệu refresh, không toast lặp.

### Phase 2 — Thảo luận

- [x] Migration comments, repository/service/controller, batch commentCount, author hydration, quyền và rate limit.
- [x] Thread chung + thread từng khoản theo lựa chọn đã chốt; optimistic pending có retry cùng clientRequestId, hiển thị lỗi an toàn tại chỗ.
- [x] Event qua stream hiện có, refetch thread đang mở khi reconnect, parity EN/VI.

### Phase 3 — Chốt và hòa sổ

- [x] Migration finalization, API chốt/history/reopen, lock guards cho mọi đường ghi và audit.
- [x] Hộp xác nhận OWNER, báo cáo chốt, banner read-only/mở lại có lý do; vẫn ghi/xác nhận nhận tiền được.
- [x] Phân biệt công nợ tạm tính, đã chốt/còn nợ và đã hòa sổ; giữ cách ghi ứng tiền trong chuyến, không tạo flow chuyển tiền thật.

### Test matrix và commands kiểm chứng

| Nhóm | Trường hợp bắt buộc |
| --- | --- |
| Budget | null/0/currency mismatch/precision; mốc 80/100/vượt; edit trừ khoản cũ; PERSONAL không lộ; tổng nhiều khoản lớn không overflow |
| Comments | member/outsider/LEFT; author vs OWNER; parent sai trip; PERSONAL; soft-delete; XSS text; version conflict; cursor và request lặp; rate limit |
| Finalization/PostgreSQL | hai request chốt song song; chốt vs tạo/sửa/xóa; đổi budget vs chốt; pending settlement; zero/one member; reopen/chốt lại; snapshot immutable; rollback không phát event |
| Settlements | confirmed trước/sau chốt; pending không thành SETTLED; rounding delta; không chuyển trùng; LEFT household theo MVP |
| Web | preview actual/projected; banner và quyền; bình luận tại hai màn; 409 giữ form; retry idempotent; network timeout; multi-tab SSE; i18n/accessibility |

```powershell
# JDK 21+, Docker bật; Testcontainers dùng database/container tách biệt, không dùng DB đang chạy của người dùng.
cd services/trip-service
./mvnw.cmd test
./mvnw.cmd -Dtest=ExpenseFinalizationIntegrationTest test

cd ../../apps/web/tripsense
npm run i18n:check
npm run type-check
npm run lint
npm test
npm run build
```

Các command trên đã chạy; bằng chứng và giới hạn của kiểm chứng browser được ghi ở mục 9. Test tích hợp dùng PostgreSQL/Redis Testcontainers tách biệt. Kiểm chứng browser dùng chuyến đi thử riêng và xóa sau khi chạy; không ghi khoản chi thử vào chuyến đi sẵn có của người dùng.

## 8. Các lựa chọn đã được phê duyệt

1. Đã duyệt bình luận chung + từng khoản.
2. Mốc gần hết ngân sách 80%, cảnh báo nhưng vẫn cho ghi chi thực tế.
3. OWNER chốt/mở lại; chốt phần chi tiêu không tự archive toàn bộ chuyến đi.
4. Chặn chốt khi còn giao dịch chờ xác nhận; giữ khả năng ghi ứng tiền trong chuyến.

## Human Approval Gate

Kế hoạch mới phải được duyệt theo [AGENTS.md](../../AGENTS.md) và [feature-planning skill](../../.agents/skills/feature-planning/SKILL.md): “Do not write or modify application code until the user explicitly says the equivalent of `Approved`, `Implement`, or `Proceed`.”

Người dùng đã duyệt triển khai ngày 2026-12-13. Theo dõi bằng chứng kiểm thử và nghiệm thu bên dưới khi hoàn tất; không coi lỗi Pending đã sửa trước kiểm chứng.

## 9. Kết quả triển khai và review — 2026-12-13

Đã triển khai Phase 1–3 trong trip-service và web: budget actual/projected, cảnh báo 80%/100%/vượt, bình luận chung và từng khoản GROUP, chốt/history/mở lại sổ, snapshot bất biến và trạng thái công nợ. Hai màn trip dùng chung component; locale EN/VI có parity. Chốt không tự archive trip hay thực hiện chuyển tiền thật.

Đã bổ sung timeout 20 giây cho request chi tiêu, timeout 15 giây cho refresh token, giữ khóa idempotency khi retry khoản chi/thanh toán/chốt/bình luận. Các subscriber notification/collaboration trong cùng tab dùng chung transport theo auth scope; tab ẩn ngắt stream và khi hiện lại refetch cả lịch trình lẫn chi tiêu/bình luận. Không thêm SSE endpoint. Đã kiểm tra parser với heartbeat comment và resync frame.

### Bằng chứng kiểm chứng

| Kiểm tra | Kết quả |
| --- | --- |
| Toàn bộ trip-service, JDK 21 | 338 tests trong 56 report của lần chạy hiện tại; 0 failures/errors/skipped, Maven exit 0. Không tính report PayOs cũ còn trong target từ tháng 11. |
| ExpenseFinalizationIntegrationTest chạy lại | 5 tests đạt trên PostgreSQL/Redis thật; gồm khóa/concurrency, quyền, comments, pending settlement, reopen và retry khoản đã lưu sau khi chốt. |
| Toàn bộ web | 150 files, 751 tests đạt. |
| Kiểm tra UI sau thay đổi cuối | 4 tests của budget/lifecycle/comment và panel đạt. |
| i18n, TypeScript, lint, production build | Đạt; lint 0 errors, còn 397 warnings của toàn repo. Vitest panel có cảnh báo môi trường act nhưng không có test lỗi. |
| Browser qua Gateway, 3 tab đã đăng nhập | Hai tab hidden không giữ stream; tab visible có đúng 2 stream notification/collaboration. Lưu khoản 110.000đ thành công HTTP 201 trong 44 ms, budget 100.000đ hiển thị 110% và vượt 10.000đ. Retry cùng key vẫn đúng 1 khoản. |
| Browser bình luận/chốt/mở lại | Gửi được 1 bình luận chung và 1 bình luận khoản; chốt hiển thị SETTLED với fixture 1 người, xem được báo cáo; đổi budget khi khóa trả 409; mở lại thành OPEN và đổi budget thành 200.000đ được. Fixture đã xóa sau chạy. |
| Docker local | Build lại và recreate trip-service từ image mới; migration V20261213230000 đã áp dụng. Web tại http://localhost:3000. |

### Review triển khai

- Architecture: giữ quyền sở hữu trong trip-service, Gateway route cũ, không service mới hoặc truy cập DB dịch vụ khác. Event chỉ invalidation sau commit, profile hydrate ngoài khóa tài chính.
- Database: migration additive, composite FK ràng buộc parent cùng trip, unique request receipt, index thread/history/count, CHECK content NULL tường minh. Thao tác tài chính theo Trip → Ledger; snapshot không ghi đè khi thanh toán hoặc mở lại.
- Security: kiểm tra membership/OWNER/author và parent ở backend; PERSONAL không có thread/count công khai; text được render bằng React, không HTML; giới hạn ghi Redis và Retry-After; không đưa body bình luận/token vào event/audit. Kiểm thử cross-trip, outsider, quyền tác giả và moderation đạt.
- PR review: không phát hiện BLOCKER/HIGH trong phần mở rộng. Đã sửa retry khoản sau khi chốt, giữ request ID thanh toán qua lỗi mạng, batch hydrate/count, định dạng báo cáo theo currency của snapshot và refetch tài chính khi tab trở lại.

### Điểm chưa thể kết luận về lỗi Pending cũ

Thử chủ động mở 6 stream trước luồng UI vẫn không tái hiện được ảnh treo ban đầu: cả 6 stream trả 200 và preview thứ bảy trả 200 trong 17 ms. Vì vậy không có bằng chứng khẳng định giới hạn kết nối SSE là nguyên nhân sự cố cũ. Luồng mới đã được xác minh lưu thật với nhiều tab và có timeout/retry, nhưng đây không phải chứng minh nguyên nhân cũ đã được loại bỏ.

Phase 1–3 và phần timeout/subscription/luồng lưu của Phase 0 đã hoàn tất. Giữ trạng thái tổng thể IMPLEMENTING và AC-8 chưa đánh dấu hoàn tất cho đến khi có trace tái hiện sự cố Pending gốc; không dùng kết quả health hoặc unit test để thay bằng chứng đó. Đây là giới hạn xác minh sự cố, không phải yêu cầu phê duyệt triển khai lại.

## 10. Khắc phục review PR #156

- PATCH giữ entity share có cùng composite ID, chỉ delete người không còn trong phần chia; bỏ bulk-delete shares. Regression PostgreSQL bao phủ cả SHARES/EXACT/ITEMIZED: sửa ghi chú, đổi tiền và bỏ người khỏi khoản; đọc lại shares và overview sau mỗi lần lưu. Không đổi schema/API hoặc tự sửa dữ liệu tiền của người dùng.
- Rời trip kiểm tra netRoundedMinor của hộ và pending settlement, thống nhất với trạng thái hòa sổ; vẫn giữ sai số chính xác trong sao kê. Test tích hợp xác minh người đã trả theo gợi ý được rời khi còn residual, người thanh toán qua đại diện được rời khi hộ cân bằng, và pending vẫn bị chặn.
- Danh sách khoản chi dùng infinite query, giữ các trang đã tải và có nút tải thêm. Lỗi trang sau hiển thị tại chỗ và cho retry; không thay cả màn bằng error. Test hook và UI bao phủ khoản thứ 101 và lỗi tải thêm.
- Theo yêu cầu trực tiếp, bỏ sao chép Zalo/Messenger hoàn toàn khỏi cả hai chế độ, kể cả helper, barrel export, locale và test riêng của helper đã xóa. Test UI xác nhận nút không còn.
- Toàn bộ backend: 344 tests / 56 report của lần chạy mới, 0 failures/errors/skipped. Toàn bộ web: 756 tests / 150 files đạt. i18n, TypeScript, lint (0 errors; 397 warnings toàn repo), production build và build Docker trip-service đạt.
- Browser qua Gateway với trip thử riêng: tải thêm thấy khoản cũ thứ 101; cả hai chế độ không còn nút sao chép. Trip thử được archive qua API sau kiểm chứng. Các phép thử không dùng chuyến đi của người dùng.
- Chạy lại đúng probe từng tái hiện lỗi trên Docker mới: PATCH SHARES đổi tiền trả 200 với phần chia 60.000/60.000; PATCH ITEMIZED chỉ sửa ghi chú trả 200 và đọc lại vẫn giữ 73.333/36.667; overview sau sửa trả 200.
- Architecture/database/security/PR review sau sửa: không thay ownership, contract, migration hay quyền truy cập; không phát hiện BLOCKER/HIGH còn lại trong các thay đổi khắc phục. Sự cố Pending cũ vẫn có giới hạn xác minh nêu ở mục 9.

`STATUS: IMPLEMENTING`
