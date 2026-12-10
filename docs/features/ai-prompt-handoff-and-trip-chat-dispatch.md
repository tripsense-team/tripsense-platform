# Reliable Trip-to-AI Prompt Handoff & New Chat Dispatch — Specification & Implementation Plan

`STATUS: DONE`

- **Human Approval**: Approved by user on 2026-12-10 (`"Approved"`).

- **Owner Surface**: `apps/web/tripsense` (zero backend / `services/ai-service` / `services/trip-service` / `services/api-gateway` changes)
- **Affected Components**:
  - `apps/web/tripsense/src/components/chat/shell.tsx`
  - `apps/web/tripsense/src/hooks/use-active-chat.tsx`
  - `apps/web/tripsense/src/features/trip-management/components/trip-detail-screen.tsx`
  - `apps/web/tripsense/src/app/(main)/trips/new/page.tsx`
  - `apps/web/tripsense/src/features/social-post/components/trip-sharing-workspace.tsx`
- **Created Date**: 2026-12-10
- **Target PR Boundary**: Single atomic Frontend PR (`apps/web/tripsense` — prompt handoff helper, `ChatShell` dispatch lifecycle, `useActiveChat` URL preservation, `TripDetailScreen` IME/routing alignment, and Vitest regression tests)

---

## 1. Goal & Requirements

### 1.1 Problem Statement & User Goal

1. **Prompt bị mất hoàn toàn sau khi điều hướng sang AI Planner**:
   - Từ ô nhập liệu *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"* trong [trip-detail-screen.tsx](../../../apps/web/tripsense/src/features/trip-management/components/trip-detail-screen.tsx) (cũng như `/trips/new` và `trip-sharing-workspace.tsx`), hệ thống lưu prompt vào `sessionStorage.setItem("tripsense:initial-ai-prompt", text)` rồi gọi `router.push("/ai-planner?tripId=...")` (hoặc `/ai-planner/${chatId}?tripId=...`).
   - Tại [shell.tsx](../../../apps/web/tripsense/src/components/chat/shell.tsx) (dòng 778–796), `useEffect` nhận prompt đang:
     - Đánh dấu `initialPromptDispatchedRef.current = true` **và gọi `sessionStorage.removeItem(...)` ngay trước khi đặt `setTimeout(..., 400)`**.
     - Khi React StrictMode unmount/remount trong dev mode **hoặc** khi reference `sendMessage` thay đổi trong 400ms (do `useAuthStore` hydrate / `transport` cập nhật trong `use-active-chat.tsx`), cleanup `clearTimeout(timer)` hủy timeout; lần chạy lại thấy `initialPromptDispatchedRef.current === true` và `sessionStorage` đã bị xóa → **`sendMessage` không bao giờ được gọi**.
2. **Tạo ra đoạn chat mới trống rỗng trên AI Planner**:
   - Khi điều hướng `/ai-planner?tripId=...`, `ActiveChatProvider` tạo một `chatId` UUID mới và `ChatShell` gọi ngay `linkChatToTrip(chatId, tripIdParam, null, locale)` (`PUT /chats/${chatId}/trip`) lúc mount, lưu một session trống rỗng gắn vào chuyến đi dù prompt chưa hề được gửi.
3. **Thiếu đồng bộ ngữ cảnh `tripId` & lịch sử chat khi tự gửi**:
   - `ChatShell` chưa đợi `!isHistoryLoading` hoàn tất (khi mở `/ai-planner/[chatId]?tripId=...`) và chưa gắn `tripIdParam` đồng bộ vào `syncTripContext` trước thời điểm gửi tin nhắn đầu tiên, đồng thời `useActiveChat.sendMessage` dùng `window.history.replaceState(null, "", `/ai-planner/${chatId}`)` làm mất query `?tripId=...` trên thanh URL.
4. **Hành vi tạo chat mới vs tiếp tục chat cũ & bộ gõ tiếng Việt IME**:
   - Placeholder ghi *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"*, nhưng `handleSendPromptToAi` lại kiểm tra `tripChatSessions[0]` để mở lại chat cũ nếu đã có chat; đồng thời `onKeyDown` chưa chặn `e.nativeEvent.isComposing` cho bộ gõ tiếng Việt Telex/VNI.

### 1.2 User Flows & Journey

1. Người dùng đứng ở chi tiết chuyến đi (`/trips/[id]` hoặc các điểm handoff `/trips/new`, `trip-sharing-workspace`) nhập prompt (hỗ trợ gõ dấu tiếng Việt IME) và nhấn **Enter** hoặc nút **Gửi**.
2. Hệ thống lưu handoff prompt có gắn `tripId` đích (và timestamp TTL ngắn) vào `sessionStorage`, giữ nguyên nút điều hướng sạch:
   - Từ ô *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"* → mở `/ai-planner?tripId=${trip.id}` để tạo đúng 1 cuộc trò chuyện mới cho chuyến đi (các cuộc trò chuyện cũ vẫn truy cập trực tiếp qua khối `Đoạn chat` phía trên).
3. Trang AI Planner mount `ActiveChatProvider` + `ChatShell`:
   - `syncTripContext` nhận ngay `tripId: activeTrip?.id ?? tripIdParam` từ đầu (không đợi `getTrip` resolve mới gán vào ref).
   - Khi `!isHistoryLoading` (lịch sử chat đã sẵn sàng) và tìm thấy pending handoff khớp `tripId` (hoặc global `new` trip chưa hết hạn):
     - **Chỉ tại đúng thời điểm thực thi gửi** mới tiêu thụ (`consume` = xóa `sessionStorage` + đánh dấu `dispatched`), rồi gọi ngay `sendMessage(...)`.
     - Nếu có StrictMode cleanup trước khi callback chạy → `sessionStorage` vẫn còn nguyên để lần remount thực sự gửi đúng 1 lần duy nhất.
4. Người dùng thấy ngay tin nhắn vừa nhập xuất hiện trong khung chat mới (kèm URL giữ `?tripId=...`) và AI bắt đầu streaming phản hồi có đủ ngữ cảnh chuyến đi.

### 1.3 Scope Boundaries

- **In-Scope**:
  - Tạo module tiện ích chuẩn hóa đọc/ghi/tiêu thụ `initial-ai-prompt` an toàn (`consume-on-dispatch`, có scope theo `tripId` và TTL chống prompt mồ côi cũ).
  - Sửa lifecycle gửi prompt tự động trong `ChatShell` (`shell.tsx`): an toàn với React StrictMode, an toàn với thay đổi tham chiếu `sendMessage`, chờ `!isHistoryLoading`, đồng bộ `syncTripContext` sớm theo `tripIdParam`.
  - Cập nhật `use-active-chat.tsx`: giữ `window.location.search` khi `replaceState` chuyển `/ai-planner` → `/ai-planner/${chatId}`.
  - Cập nhật `trip-detail-screen.tsx`: bỏ qua `Enter` khi `e.nativeEvent.isComposing === true`, và thống nhất hành vi mở chat mới `/ai-planner?tripId=${trip.id}` từ ô *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"* (hoặc giữ option nếu user chọn tiếp tục chat gần nhất).
  - Đồng bộ writer ở `apps/web/tripsense/src/app/(main)/trips/new/page.tsx` và `apps/web/tripsense/src/features/social-post/components/trip-sharing-workspace.tsx`.
  - Bổ sung unit tests Vitest giả lập React `<React.StrictMode>`, `sendMessage` thay đổi tham chiếu giữa chừng, và `isHistoryLoading` transition.
- **Out-of-Scope**:
  - Không thay đổi backend `services/ai-service`, `services/trip-service`, database schema, hoặc `services/api-gateway`.
  - Không thay đổi giao diện `TripLinkedChatsPanel` hay luồng `CreateTripModal` sẵn có bên trong `ChatShell` (`handleTripCreatedWithPrompt` gọi `sendMessage` trực tiếp trong cùng component nên không bị bug handoff qua route).

### 1.4 Acceptance Criteria

- [x] **AC-1 (Zero Dropped Prompt dưới React StrictMode & Re-render)**:
  - Nhập prompt tại chi tiết chuyến đi (`/trips/[id]`) rồi nhấn `Enter` → khi sang AI Planner, prompt **luôn** được gửi đi **đúng 1 lần**, không bị mất dưới React `<StrictMode>` hay khi `sendMessage`/`transport` cập nhật tham chiếu trong 500ms đầu.
- [x] **AC-2 (Trip Context Integrity)**:
  - Tin nhắn tự động gửi đầu tiên từ handoff luôn mang kèm `tripId` trong `prepareSendMessagesRequest`, và URL sau `replaceState` giữ lại query `?tripId=...`.
- [x] **AC-3 (Scope & TTL Protection)**:
  - Nếu người dùng bỏ dở hoặc quay lại sau (> 5 phút) hoặc mở một trip khác (`?tripId=B` trong khi prompt cũ lưu cho `tripId=A`), prompt cũ không tự bắn nhầm vào trip khác và được dọn dẹp sạch.
- [x] **AC-4 (Vietnamese IME Safe & Existing Chat History Safe)**:
  - Nhấn `Enter` để xác nhận ký tự khi đang gõ dấu tiếng Việt (`isComposing === true`) không submit nhầm prompt chưa hoàn thiện.
  - Khi mở handoff tới một `chatId` đã có sẵn (nếu đi qua `/ai-planner/[chatId]?tripId=...`), không gửi trước khi `isHistoryLoading === false`.

---

## 2. Architecture & Service Boundaries

### 2.1 Interaction Diagram / Data Flow

```text
[TripDetailScreen / /trips/new / TripSharingWorkspace]
   │ 1. Enter (non-composing) / Click Send
   │ 2. writePendingAiPrompt({ prompt, tripId }) -> sessionStorage
   │ 3. router.push("/ai-planner?tripId=<tripId>")
   ▼
[AiPlannerPage -> ActiveChatProvider -> ChatShell]
   │ 4. syncTripContext({ tripId: activeTrip?.id ?? tripIdParam, tripPreferences })
   │ 5. Wait: isAuthenticated && !isHistoryLoading && has pending prompt for tripId
   │ 6. Atomic consume (removeItem ONLY inside active execution, guarded by ref/in-flight lock)
   │ 7. sendMessage({ parts: [{ text, type: "text" }], role: "user" })
   │    └── history.replaceState(..., "/ai-planner/<chatId>" + window.location.search)
   ▼
[API Gateway (:8080) /api/ai/v2/chat] ──> [services/ai-service] (không đổi contract)
```

### 2.2 Service Ownership & Communication

| Component | Responsibility | Communication |
| --- | --- | --- |
| `apps/web/tripsense` (`initial-ai-prompt` helper + `ChatShell` + `useActiveChat` + `TripDetailScreen`) | Lưu trữ tạm prompt handoff trên client (`sessionStorage`), đảm bảo dispatch đúng 1 lần khi ChatShell sẵn sàng, giữ ngữ cảnh `tripId`. | Client Router + `sessionStorage` + REST/SSE qua API Gateway |
| `services/ai-service` | Tiếp nhận `POST /api/ai/v2/chat` và `PUT /chats/{chatId}/trip` như hiện tại. | Không thay đổi |

### 2.3 Architecture Guardrails Verification

- [x] Toàn bộ request AI vẫn đi qua API Gateway.
- [x] Không query chéo DB, không thêm endpoint hoặc migration thừa.
- [x] Không lưu secret hay thông tin nhạy cảm vào `sessionStorage` (chỉ lưu nội dung prompt người dùng vừa nhập + `tripId` + timestamp).

---

## 3. API & Event Contracts

Không có thay đổi REST API hay Kafka event nào. Giữ nguyên contract hiện hành của `POST /api/ai/v2/chat` và `PUT /chats/{chatId}/trip`.

### Client Storage Contract (`sessionStorage["tripsense:initial-ai-prompt"]`)

```ts
export interface PendingAiPromptPayload {
  prompt: string;
  tripId?: string | null;
  createdAt: number;
}
```

- Tương thích ngược: reader hỗ trợ đọc cả JSON `PendingAiPromptPayload` lẫn chuỗi plain-text cũ (nếu có tab/code khác ghi dạng string thuần).
- TTL mặc định: `5 * 60 * 1000` (5 phút). Hết hạn sẽ bị bỏ qua và xóa sạch.
- Khớp ngữ cảnh: nếu payload có `tripId`, chỉ tiêu thụ & gửi khi `tripIdParam === payload.tripId` (nếu mở thẳng `/ai-planner?tripId=X` với payload của `tripId=Y`, giữ nguyên hoặc không gửi nhầm sang `Y`).

---

## 4. Data Model & Migrations

Không áp dụng — không có thay đổi cơ sở dữ liệu hay Flyway migration.

---

## 5. Security & Trust Boundaries

| Risk Area | Mitigation Strategy |
| --- | --- |
| **Cross-Trip Prompt Leak** | Payload gắn `tripId` và kiểm tra khớp `tripIdParam === payload.tripId` + TTL 5 phút trước khi dispatch, tránh prompt của trip A bắn nhầm vào trip B. |
| **Double Submit / Replay** | Guard kép bằng `consumedPromptKeyRef` + `sessionStorage.removeItem` thực hiện nguyên tử ngay trước khi gọi `sendMessage(...)`. |
| **Sensitive Logging** | Không ghi nội dung prompt người dùng ra console logs; dùng cấu trúc helper sạch. |

---

## 6. Devil's Advocate & Technical Trade-offs

| Khía cạnh | Thách thức / Rủi ro | Giải pháp & Trade-off |
| --- | --- | --- |
| **StrictMode & `clearTimeout` làm mất prompt** | Cleanup của StrictMode hoặc re-render hủy `setTimeout(400)` sau khi `sessionStorage` đã bị xóa. | **Chọn**: Chuyển thao tác `sessionStorage.removeItem` vào **bên trong callback thực thi** (ngay dòng trên `sendMessage`) kết hợp `useRef` bảo vệ chống chạy đúp; nếu timer bị cleanup ở lần mount 1 thì `sessionStorage` vẫn còn nguyên cho lần remount 2. **Từ bỏ**: passing `?prompt=...` lên URL query string vì prompt dài làm xấu URL, dính lịch sử browser Back/Forward (F5 lại gửi lại prompt!), và dễ đụng giới hạn độ dài URL. |
| **Tạo chat mới vs nối tiếp chat gần nhất từ `TripDetailScreen`** | Ô nhập ở `TripDetailScreen` ghi *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"*, nhưng code cũ (`handleSendPromptToAi`) lại mở `tripChatSessions[0]` nếu đã có chat. | **Chọn (Khuyến nghị)**: Đúng theo text hiển thị trên UI — luôn mở `/ai-planner?tripId=${trip.id}` (tạo 1 cuộc trò chuyện mới riêng cho prompt mới), còn các cuộc trò chuyện cũ vẫn bấm mở ngay trong mục `Đoạn chat` phía trên. *(Chờ xác nhận của bạn ở bước Approve nếu bạn muốn giữ hành vi mở tiếp `latestChat` thay vì tạo chat mới.)* |
| **`linkChatToTrip` chạy trước khi prompt được gửi** | Nếu user bấm vào `/ai-planner?tripId=...` rồi đóng tab ngay (hoặc chưa gửi gì), backend đã có 1 session rỗng gắn với trip. | Trong phạm vi PR này, khi bug mất prompt được sửa triệt để thì mỗi lần gửi prompt từ trip sẽ **gửi tin nhắn ngay lập tức** vào `chatId` mới đó thay vì để session trống. Trì hoãn "lazy link only on first message" để không phá flow silent-link khi user bấm *"New AI Chat"* thuần túy. |

---

## 7. Phased Implementation Tasks & Verification

### Phase 1: Frontend Prompt Handoff & Dispatch Fix (`apps/web/tripsense`)
- [x] **Task 1.1**: Tạo helper `apps/web/tripsense/src/lib/pending-ai-prompt.ts` (`setPendingAiPrompt`, `peekPendingAiPrompt`, `consumePendingAiPrompt`, hỗ trợ cả JSON + legacy plain string, TTL 5 phút, match `tripId`).
- [x] **Task 1.2**: Cập nhật [shell.tsx](../../../apps/web/tripsense/src/components/chat/shell.tsx):
  - Đồng bộ `syncTripContext` sớm khi `tripIdParam` tồn tại (`tripId: activeTrip?.id ?? tripIdParam ?? null`).
  - Thay `useEffect` auto-dispatch bằng logic chờ `!isHistoryLoading`, chỉ `consumePendingAiPrompt` **ngay trước khi** gọi `sendMessage(...)`, an toàn tuyệt đối với React StrictMode và `sendMessage` reference updates.
- [x] **Task 1.3**: Cập nhật [use-active-chat.tsx](../../../apps/web/tripsense/src/hooks/use-active-chat.tsx): giữ `window.location.search` khi chạy `window.history.replaceState`.
- [x] **Task 1.4**: Cập nhật [trip-detail-screen.tsx](../../../apps/web/tripsense/src/features/trip-management/components/trip-detail-screen.tsx), [new/page.tsx](../../../apps/web/tripsense/src/app/(main)/trips/new/page.tsx), và [trip-sharing-workspace.tsx](../../../apps/web/tripsense/src/features/social-post/components/trip-sharing-workspace.tsx) sử dụng `setPendingAiPrompt`; bổ sung `!e.nativeEvent.isComposing` cho `onKeyDown` tại `TripDetailScreen`, và thống nhất routing `/ai-planner?tripId=${trip.id}` theo placeholder *"Bắt đầu cuộc trò chuyện mới cho chuyến đi này"*.
- [x] **Task 1.5**: Viết Vitest unit/component tests tại `apps/web/tripsense/src/lib/__tests__/pending-ai-prompt.test.ts` (TTL, `tripId` scope, legacy fallback, React StrictMode double-mount & delayed `isHistoryLoading`).

### Verification Results
- `cd apps/web/tripsense && npm run type-check` (`tsc --noEmit`) → **PASS** (0 errors).
- `npx eslint` trên toàn bộ các file đã tạo/chỉnh sửa → **PASS** (0 errors).
- `npx vitest run src/lib/__tests__/pending-ai-prompt.test.ts src/components/chat/__tests__/ src/features/trip-management/components/` → **24/24 test files PASS, 113/113 tests PASS**.
- `git diff --check` → **PASS**.

---

## Human Approval Gate

```text
STATUS: DONE
```
> Đã hoàn thành triển khai và vượt qua đầy đủ các bước kiểm chứng Frontend.
