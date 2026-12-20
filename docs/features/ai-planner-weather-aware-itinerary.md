# AI Planner Weather-Aware Itinerary — Specification & Implementation Plan

`STATUS: IMPLEMENTING` — Phase 1–3 đã viết xong, chờ bạn test local (2026-12-20)

- **Owner Service**: `services/ai-service`
- **Affected Components**: `services/ai-service` (chính). Không đổi `services/api-gateway`, không đổi database, không đổi web/mobile trong phạm vi này.
- **Created Date**: 2026-12-20
- **Target PR Boundaries**: [Phase 1 (Forecast client + phân loại, thuần hàm, có test), Phase 2 (Nạp thời tiết vào ngữ cảnh + prompt), Phase 3 (Guard xác định khi tạo proposal), Phase 4 (Tuỳ chọn: ngày quá xa dự báo)]

---

## 1. Goal & Requirements

### 1.1 Problem Statement & User Goal

Trang `/ai-planner` lập lịch trình mà không biết thời tiết các ngày đi. Ví dụ đi ngày 21–22, ngày 21 mưa to mà AI vẫn xếp bãi biển, đèo, chợ đêm. Người dùng muốn: khi nhận prompt, hệ thống **tra thời tiết đúng các ngày đi trước**, rồi mới lập lịch trình phù hợp.

### 1.2 Hiện trạng (đã kiểm trong code `dev` `f1426e10`, 2026-12-20)

| Điểm | Thực tế | Hệ quả |
| --- | --- | --- |
| Tool `getWeather` (`src/ai/tools/get-weather.ts`) | Có, gọi Open-Meteo, đăng ký ở `routes/chat.ts` (khối `tools`). | Tồn tại nhưng… |
| Dữ liệu tool trả về | Chỉ `current=temperature_2m`, `hourly=temperature_2m`, `daily=sunrise,sunset`. Không có xác suất mưa, lượng mưa, mã thời tiết (WMO). Không nhận khoảng ngày. | Không thể biết riêng ngày 21 có mưa hay không. |
| Khi nào được gọi | Do model tự quyết. `prompts.ts` (nhánh "TRƯỜNG HỢP 2") yêu cầu gọi `createTripProposal` ngay, không nhắc thời tiết; mục "HƯỚNG DẪN SỬ DỤNG CÔNG CỤ" chỉ ghi "khi cần". | Gần như chỉ chạy khi người dùng hỏi thời tiết. |
| Tool lập lịch (`createTripProposal`, `prepareTripCandidates`, `replaceDayItinerary`, …) | Không có logic thời tiết hay trong nhà/ngoài trời. | Lịch trình không thể thích nghi. |

### 1.3 User Flows & Journey

1. Người dùng nhắn "đi Đà Nẵng 21–22 tháng này" (hoặc đã có chuyến đi liên kết với ngày cụ thể).
2. Khi brief đã có **điểm đến + ngày do người dùng chọn** (`brief.where.destinationText`, `brief.when.startDate/endDate` với `when.type !== "flexible"`), ai-service tự tra dự báo theo ngày cho đúng khoảng ngày đó, **trước khi** gọi model.
3. Hệ thống phân loại từng ngày bằng quy tắc xác định (mục 2.3) và đưa tóm tắt vào ngữ cảnh hệ thống.
4. Model lập lịch theo quy tắc: ngày xấu → ưu tiên trong nhà; hoạt động ngoài trời dời sang ngày tốt; nói rõ lý do ngắn gọn trong câu trả lời.
5. Khi `createTripProposal` được gọi, một guard xác định kiểm lại: ngày xấu chứa hoạt động ngoài trời → trả lỗi có mã để model sửa (tối đa 1 lần), không lặp vô hạn.
6. Nếu không tra được thời tiết (lỗi mạng, ngày quá xa) hoặc người dùng **chưa nói ngày đi** (chỉ nói số ngày, "tháng sau", "cuối tuần…" chưa chốt) → **không tự gọi API thời tiết**, hành vi như hiện tại, kèm ghi chú trung thực "chưa có dự báo" và gợi ý người dùng chốt ngày để AI xếp theo thời tiết.

> **Lưu ý đã kiểm trong code**: `updateTripPlanningBrief` (`resolveFlexibleDates`) tự điền `startDate/endDate` tạm (hôm nay + 7 ngày, hoặc ngày đầu của tháng người dùng nêu) khi người dùng chỉ nói số ngày, và đánh dấu `type: "flexible"`. Đó là ngày giả định để tạo chuyến đi, **không** phải ngày người dùng chọn, nên tuyệt đối không dùng chúng để tra dự báo.

### 1.4 Scope Boundaries

- **In-Scope**:
  - Mở rộng nguồn dữ liệu: dự báo **theo ngày** (mã thời tiết, xác suất mưa tối đa, tổng lượng mưa, nhiệt độ cao/thấp) cho khoảng ngày đi.
  - Module phân loại thuần hàm, có test (quy tắc kinh doanh phải rõ ràng, kiểm thử được; AI chỉ hỗ trợ quyết định).
  - Tự nạp tóm tắt thời tiết vào system prompt khi brief đủ điểm đến + ngày.
  - Sửa `getWeather` để trả đủ trường mưa và nhận `startDate`/`endDate`, dùng cho câu hỏi thời tiết giữa hội thoại.
  - Guard xác định trong `createTripProposal` (Phase 3).
  - Cache trong bộ nhớ, timeout, fail-open.
- **Out-of-Scope**:
  - Hiển thị chip/icon thời tiết trên giao diện web/mobile (có thể làm sau, cần plan riêng).
  - Cảnh báo thiên tai, push notification khi dự báo đổi.
  - Lưu lịch sử thời tiết vào DB.
  - Thay đổi hợp đồng proposal (không thêm trường mới vào `createTripProposalSchema`).
  - Tự đổi lịch trình đã lưu khi dự báo thay đổi sau này.

### 1.5 Acceptance Criteria

- [ ] AC-1: Với brief có điểm đến + khoảng ngày nằm trong 16 ngày tới, trước lượt gọi model ai-service có tóm tắt thời tiết **từng ngày** trong ngữ cảnh (kiểm bằng log/test).
- [ ] AC-2: Ngày có xác suất mưa ≥ 60% hoặc tổng mưa ≥ 10 mm hoặc mã WMO mưa rào/giông được phân loại `POOR`; quy tắc nằm trong một hàm thuần có test biên.
- [ ] AC-3: Với ngày `POOR`, lịch trình do `createTripProposal` tạo không chứa hoạt động ngoài trời (theo mục 2.4), hoặc phản hồi nêu lý do rõ ràng.
- [ ] AC-4: Khi Open-Meteo lỗi/timeout (> 3 giây), luồng chat **không** chậm thêm quá 3 giây và không lỗi; lịch trình vẫn được tạo, câu trả lời không bịa dự báo.
- [ ] AC-5: Ngày đi ngoài tầm dự báo, hoặc brief có `when.type === "flexible"` (ngày tạm do hệ thống điền): **không gọi** Open-Meteo, không hiển thị dự báo giả; có ghi chú "chưa có dự báo".
- [ ] AC-6: `getWeather` trả được dự báo theo ngày có trường mưa khi người dùng hỏi "ngày 21 có mưa không".
- [ ] AC-7: Không gửi thông tin định danh người dùng tới Open-Meteo; không rò rỉ lỗi thô ra người dùng.
- [ ] AC-8: `npm test` trong `services/ai-service` xanh, gồm test mới; không làm hỏng golden eval hiện có.

---

## 2. Architecture & Service Boundaries

### 2.1 Data Flow

```text
[Web /ai-planner] -> (SSE) -> [API Gateway] -> [ai-service routes/chat.ts]
                                                    |
                          brief có where + startDate/endDate? ----no----> như hiện tại (+ ghi chú "chưa có dự báo")
                                                    | yes
                                                    v
                          weather/forecast.ts  --(HTTPS, timeout 3s)--> Open-Meteo geocoding + forecast
                                                    |  (cache RAM 30 phút)
                                                    v
                          weather/classify.ts  (hàm thuần: GOOD / FAIR / POOR + cờ nóng)
                                                    v
                          weatherSummary -> prompts.ts (khối "THỜI TIẾT THEO NGÀY")
                                                    v
                          model -> createTripProposal -> guard xác định (Phase 3)
```

### 2.2 Service Ownership & Communication

| Component | Trách nhiệm | Giao tiếp |
| --- | --- | --- |
| `services/ai-service` | Tra dự báo, phân loại, nạp vào prompt, guard | HTTPS ra Open-Meteo (đã dùng sẵn trong `get-weather.ts`) |
| `services/social-service` | Đã có widget thời tiết riêng (`OpenMeteoClient`) | **Không dùng chung** (xem 6.2) |
| Database | Không đổi | — |
| Kafka | Không dùng | — |

### 2.3 Quy tắc phân loại ngày (xác định, đặt trong `weather/classify.ts`)

Đầu vào mỗi ngày: `weatherCode` (WMO), `precipProbMax` (%), `precipSum` (mm), `tempMax` (°C).

| Mức | Điều kiện (OR) |
| --- | --- |
| `POOR` | `precipProbMax >= 60` · `precipSum >= 10` · mã WMO thuộc 61–67 (mưa vừa/to), 80–82 (mưa rào), 95–99 (giông) |
| `FAIR` | `30 <= precipProbMax < 60` · `2 <= precipSum < 10` · mã WMO 51–57 (mưa phùn) hoặc 45–48 (sương mù) |
| `GOOD` | các trường hợp còn lại |
| cờ `HOT` | `tempMax >= 35` (độc lập, khuyến nghị tránh ngoài trời 11:00–15:00) |

Ngưỡng là hằng số có tên, dễ chỉnh sau khi xem dữ liệu thật. Đây là điểm cần bạn duyệt (xem mục 6.4).

### 2.4 Phân loại ngoài trời / trong nhà (heuristic ban đầu)

- Ngoài trời chắc chắn: `BEACH`, `ACTIVITY`.
- `ATTRACTION`: coi là ngoài trời nếu tên/địa chỉ khớp danh sách từ khoá ngoài trời (bãi biển, núi, đèo, bán đảo, công viên, vườn, thác, hồ, cầu, chợ đêm, đồi…); ngược lại coi là trong nhà/trung tính (bảo tàng, nhà thờ, chùa, trung tâm, spa…).
- `FOOD`, `CAFE`, `STAY`: trung tính, luôn chấp nhận.
- Bước đầu **không** có trường indoor/outdoor trong place-service; nếu Phase 1 tìm thấy trường có sẵn thì dùng thay heuristic (xem 6.4).

### 2.5 Architecture Guardrails Verification

- [x] Public traffic vẫn qua API Gateway; không thêm endpoint công khai.
- [x] Không đọc DB service khác; không thêm bảng.
- [x] Khóa/credential: Open-Meteo không cần khoá; không có secret ở client.
- [x] Quy tắc nghiệp vụ (ngưỡng, phân loại, guard) tường minh và có test; AI chỉ nhận kết quả đã tính.

---

## 3. API & Event Contracts

- **REST công khai**: không đổi.
- **Tool nội bộ của model** (`getWeather`, tương thích ngược — vẫn là `city` hoặc `latitude/longitude`):
  - Thêm `startDate?: string` và `endDate?: string` (ISO `YYYY-MM-DD`, tối đa 16 ngày, kẹp vào tầm dự báo).
  - Khi có khoảng ngày trả về `days: [{ date, weatherCode, precipProbMax, precipSum, tempMax, tempMin, suitability, hot }]`; giữ lại các trường cũ để không vỡ nơi khác.
- **Open-Meteo** (ra ngoài): `GET https://api.open-meteo.com/v1/forecast?latitude=..&longitude=..&daily=weather_code,precipitation_probability_max,precipitation_sum,temperature_2m_max,temperature_2m_min&timezone=auto&start_date=..&end_date=..`
- **Kafka**: không dùng.

---

## 4. Data Model & Migrations

Không đổi schema. Cache dự báo nằm trong bộ nhớ tiến trình (Map, TTL 30 phút, giới hạn 500 mục, khoá `lat2,lon2,start,end`). Mất cache khi khởi động lại là chấp nhận được. Cache toạ độ theo tên điểm đến (TTL 24 giờ).

Rollback: tắt bằng biến môi trường `AI_WEATHER_AWARE_ENABLED=false` (mặc định `true` sau khi nghiệm thu) — không cần migration.

---

## 5. Security & Trust Boundaries

- **Quyền riêng tư**: chỉ gửi ra Open-Meteo tên điểm đến (đã là dữ liệu công khai) và toạ độ; không gửi user id, email, nội dung chat.
- **Validation**: ngày phải đúng ISO, `start <= end`, kẹp vào [hôm nay, hôm nay + 15]; tên điểm đến qua `encodeURIComponent` và giới hạn độ dài 255 (đã có ở brief).
- **Prompt injection**: tóm tắt thời tiết chỉ gồm số và nhãn do mã sinh, không chèn chuỗi tự do từ Open-Meteo vào prompt.
- **Zero-leak**: lỗi từ Open-Meteo chỉ được ghi log metadata (trạng thái, độ trễ), không trả nguyên văn cho người dùng; tuân thủ `docs/ERROR_HANDLING_AND_LOGGING_STANDARDS.md`.
- **Lạm dụng/chi phí**: cache + timeout; một lượt chat gọi tối đa 1 geocode + 1 forecast. Giới hạn tốc độ chat hiện có vẫn áp dụng.

---

## 6. Devil's Advocate & Technical Tradeoffs

### 6.1 Rủi ro và xử lý

| Rủi ro | Xử lý |
| --- | --- |
| Open-Meteo chậm làm chat chậm | Timeout 3 giây, chạy song song với bước nạp ứng viên địa điểm sẵn có, fail-open |
| Geocode sai (trùng tên) | Ưu tiên `countryCode=VN` khi điểm đến là Việt Nam; nếu không chắc thì bỏ qua dự báo thay vì đoán |
| Dự báo sai/đổi sau khi lập lịch | Lịch chỉ phản ánh dự báo lúc tạo; nêu ngày dự báo trong câu trả lời |
| Guard làm model lặp lỗi | Tối đa 1 lần trả `WEATHER_OUTDOOR_ON_POOR_DAY`; lần sau chấp nhận kèm cảnh báo |
| Tăng độ dài prompt | Tóm tắt ≤ 1 dòng/ngày, chỉ khi có dự báo |
| Heuristic ngoài trời sai | Chỉ ảnh hưởng ngày `POOR`; danh sách từ khoá nằm một chỗ, có test |

### 6.2 Phương án đã cân nhắc và loại

- **Chỉ sửa prompt, bắt model gọi `getWeather`**: rẻ nhất nhưng model vẫn có thể bỏ qua, không đảm bảo. Loại làm giải pháp chính, giữ làm bổ trợ.
- **Gọi `social-service` để lấy thời tiết**: endpoint hiện chỉ có thời tiết hiện tại cho 6 thành phố cố định; thêm phụ thuộc đồng bộ giữa hai service. Loại.
- **Dùng nhà cung cấp trả phí (OpenWeather…)**: cần API key và chi phí. Loại; Open-Meteo đã được dự án dùng sẵn.
- **Lưu dự báo vào DB**: không cần, dự báo hết hạn nhanh.

### 6.3 Giới hạn nguồn dữ liệu

Open-Meteo dự báo tối đa khoảng 16 ngày. Gói miễn phí dành cho mục đích phi thương mại; nếu sản phẩm thương mại hoá cần xem lại điều khoản.

### 6.4 Câu hỏi mở cần bạn quyết

1. **Guard cứng hay chỉ prompt?** Phase 3 trả lỗi để model sửa lịch. Nếu chỉ muốn hướng dẫn qua prompt, bỏ Phase 3 (đơn giản hơn nhưng kém đảm bảo).
2. **Ngưỡng `POOR`**: 60% hoặc 10 mm là đề xuất ban đầu, có đồng ý không?
3. **Ngày ngoài tầm dự báo**: chỉ ghi chú "chưa có dự báo" (đề xuất), hay thêm Phase 4 dùng dữ liệu khí hậu mùa (Open-Meteo archive) để gợi ý chung?
4. **Nguồn indoor/outdoor**: dùng heuristic từ khoá (đề xuất), hay thêm trường vào `place-service` (cần plan riêng cho service đó)?
5. **Giao diện**: có muốn một plan riêng hiển thị chip thời tiết từng ngày trên web/mobile không?

---

## 7. Phased Implementation Tasks & Verification

### Phase 1 — Forecast client + phân loại (thuần hàm)

- Tạo `src/ai/weather/forecast.ts` (geocode có cache, forecast theo ngày, timeout, fail-open) và `src/ai/weather/classify.ts` (mục 2.3, 2.4).
- Sửa `get-weather.ts` theo mục 3, dùng chung module trên.
- Kiểm tra trường `startDate/endDate` của `tripData` khi chuyến đi đã liên kết để dùng làm nguồn ngày khi brief chưa có.
- Test: `classify.test.ts` (biên ngưỡng, từng nhóm mã WMO), `forecast.test.ts` (mock `fetch`: thành công, timeout, 5xx, ngày ngoài tầm, cache hit).

### Phase 2 — Nạp ngữ cảnh + prompt

- Trong `routes/chat.ts`, sau khi có `effectiveBrief`/ngày chuyến đi (bỏ qua nếu `when.type === "flexible"`), gọi forecast song song với bước prefetch ứng viên; đưa `weatherSummary` vào `buildSystemPrompt` (`ai/prompts.ts`).
- Thêm khối prompt "THỜI TIẾT THEO NGÀY": ngày `POOR` ưu tiên trong nhà, chuyển ngoài trời sang ngày `GOOD`, nêu lý do một dòng; ngày `HOT` tránh ngoài trời 11:00–15:00; không bịa dự báo khi không có dữ liệu.
- Cập nhật mục "HƯỚNG DẪN SỬ DỤNG CÔNG CỤ" cho `getWeather` (nhận khoảng ngày).
- Cờ `AI_WEATHER_AWARE_ENABLED`.
- Test: kiểm tra chuỗi prompt có/không có khối thời tiết; thêm ca vào golden eval (ngày mưa → không có bãi biển).

### Phase 3 — Guard xác định trong `createTripProposal`

- Sau các kiểm tra ngày hiện có, duyệt từng ngày `POOR`: nếu có hoạt động ngoài trời (mục 2.4) thì trả `errorCode: "WEATHER_OUTDOOR_ON_POOR_DAY"` kèm danh sách ngày/hoạt động; chỉ chặn 1 lần mỗi proposal run.
- Test: `create-trip-proposal` với ngày POOR + BEACH (bị chặn lần 1, qua lần 2), ngày GOOD không bị chặn, không có dự báo không bị chặn.

### Phase 4 — Tuỳ chọn: ngày ngoài tầm dự báo

- Chỉ làm nếu bạn chọn ở 6.4.3.

### Lệnh kiểm tra

```powershell
npm --prefix services/ai-service run build
npm --prefix services/ai-service test
npm --prefix services/ai-service run eval
```

Kiểm tra thủ công sau Phase 2: hỏi AI planner một chuyến đi trong 16 ngày tới tại điểm đến đang có mưa, xác nhận lịch trình ngày mưa chủ yếu trong nhà và câu trả lời nêu lý do; ngắt mạng ra Open-Meteo (chặn host) và xác nhận chat vẫn tạo được lịch trình.

---

## 8. Quyết định khi triển khai và trạng thái

Người dùng cho phép triển khai ngày 2026-12-20 ("implement code xong cho tôi test local"). Các câu hỏi ở 6.4 chưa được trả lời riêng nên đã dùng mặc định của plan:

| Câu hỏi | Quyết định tạm |
| --- | --- |
| 6.4.1 Guard cứng | Có (Phase 3), chặn tối đa 1 lần mỗi lượt |
| 6.4.2 Ngưỡng | 60% hoặc 10 mm, nằm ở `WEATHER_THRESHOLDS` |
| 6.4.3 Ngày xa | Không làm Phase 4; chỉ ghi chú chưa có dự báo (người dùng xác nhận AI tự hỏi ngày khi thiếu) |
| 6.4.4 Indoor/outdoor | Heuristic từ khoá. `BEACH` luôn ngoài trời; `ATTRACTION`/`ACTIVITY` ngoài trời nếu tên/địa chỉ khớp từ khoá; `FOOD`/`CAFE`/`STAY` trung tính |
| 6.4.5 Giao diện | Không làm |

Đã làm: Phase 1 (`src/ai/weather/classify.ts`, `forecast.ts`, `itinerary-weather.ts`, sửa `get-weather.ts`), Phase 2 (nạp ngữ cảnh trong `routes/chat.ts`, khối prompt trong `ai/prompts.ts`, cờ `AI_WEATHER_AWARE_ENABLED=false` để tắt), Phase 3 (guard trong `create-trip-proposal.ts`).
Kiểm tra: `npm test` (107 bài, gồm 14 bài mới ở `src/ai/weather/weather.test.ts`), thử Open-Meteo thật cho Đà Nẵng.
Đã chạy thử thật (2026-12-20): ai-service chạy bằng Node trên máy (Postgres giả lập bằng pglite, Gemini thật, Open-Meteo thật), gọi `POST /api/ai/chat`.
- Đà Nẵng 21–22/12 (cả hai ngày mưa): proposal đầu có Chùa Linh Ứng, Cầu Rồng, Cầu Tình Yêu, Mỹ Khê bị guard chặn; model làm lại với Bảo tàng Chăm, Bảo tàng Mỹ thuật, quán cà phê.
- Không nói ngày: không tra dự báo, model hỏi lại như cũ. Ngày 15–16/03/2027 (ngoài 16 ngày): không có dự báo, lập lịch như cũ.
- Phát hiện khi chạy thử và đã sửa: khi người dùng nêu ngày ngay tin đầu, brief chưa có ngày lúc bắt đầu lượt (và đôi khi model làm hỏng lệnh `updateTripPlanningBrief`), nên guard tra dự báo ngay khi tạo proposal, với trường tuỳ chọn `startDate` của `createTripProposal` làm nguồn dự phòng. Timeout dự báo nâng lên 6 giây (từ máy này mỗi lần tra mất khoảng 2 giây, thỉnh thoảng quá hạn).
Chưa kiểm: giao diện web; guard chỉ có test cho phần phát hiện (`findOutdoorOnPoorDays`), phần còn lại kiểm bằng lần chạy tay ở trên; tỉ lệ Open-Meteo quá hạn khi chạy cùng lúc nhiều việc.
