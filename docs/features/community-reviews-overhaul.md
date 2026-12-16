# Community Reviews Overhaul — Specification & Implementation Plan

`STATUS: DONE`

- **Owner Service**: `services/social-service`
- **Affected Components**: `services/social-service`, `services/api-gateway`, `apps/web/tripsense`
- **Created Date**: 2026-12-13
- **Related Plans**: [save-add-place-and-community-reviews.md](./save-add-place-and-community-reviews.md), [admin-reviews-and-trips-management.md](./admin-reviews-and-trips-management.md), [shared-place-templates-and-partner-workspaces.md](./shared-place-templates-and-partner-workspaces.md)
- **Target PR Boundaries**:
  - Phase 1: `social-service` Flyway migration, entities/DTOs, read/write/helpful/media APIs & unit/slice tests
  - Phase 2: `api-gateway` rate-limit route inclusion & feature-flag config alignment
  - Phase 3: `apps/web/tripsense` unified Place Detail & Saved Modal reviews UI, breakdown/filter/sort, helpful votes, composer (rating/tags/photos), i18n (`en.json`/`vi.json`), and Vitest tests

---

## 1. Goal & Requirements

### 1.1 Problem Statement & User Goal

TripSense already has `place_reviews` in `social-service`, report endpoints, and `/admin/reviews` moderation, yet the end-user Community Reviews experience is broken and misleading:

1. **Write-disabled by default**: `NEXT_PUBLIC_COMMUNITY_REVIEW_WRITES_ENABLED` and `COMMUNITY_REVIEWS_WRITE_ENABLED` default to `false`, hiding write/edit/delete controls.
2. **Read fragility**: `PlaceReviewService.list()` calls `PlaceClient.requireCanonical(placeRef)` synchronously on every read, failing the whole section with *"Tạm thời không tải được đánh giá cộng đồng"* whenever `place-service` validation fails/times out or when reading non-canonical refs.
3. **Disconnected UI & dead button**: In `PlaceDetailContent` (`#section-reviews`), `+ Viết đánh giá` at the top of the Google/ZioMap block has no `onClick` handler, while `CommunityReviewsSection` sits far below. Meanwhile, `PlaceDetailModal` (used on `/saved`) does not mount `CommunityReviewsSection` at all.
4. **Hardcoded fake data**: `CommunityReviewsSection` renders a hardcoded `"Đã lưu trú"` (`verifiedStay`) badge and fake `"Phản hồi từ chủ cơ sở"` (`partnerResponseDefault`) box on every single review card—without any real booking verification or partner-reply backend.
5. **Limited utility**: Users cannot see a 5★–1★ distribution, filter by star rating, sort reviews, mark reviews helpful, tag trip context (`companionType` / `highlights`), or attach real photos.

This overhaul turns Community Reviews into a truthful, reliable, complete feature where users can view, filter, sort, write, edit, delete, attach photos to, vote helpful on, and report genuine TripSense community reviews across all place detail views.

### 1.2 User Flows & Journey

1. **View & Filter Reviews (`PlaceDetailContent` & `/saved` `PlaceDetailModal`)**:
   - `#section-reviews` shows **TripSense Community Reviews** cleanly alongside clearly separated **Google/Provider Reference Reviews**.
   - Header displays TripSense average rating, total review count, and a 5★ → 1★ breakdown bar chart.
   - If the signed-in user already published a review, it is pinned at top as `"Đánh giá của bạn"` with Edit/Delete actions.
   - Users filter by star rating (`All`, `5★`..`1★`) and sort (`Recent`, `Highest`, `Lowest`, `Most Helpful`).
2. **Write / Edit / Delete Review**:
   - Clicking `+ Viết đánh giá` (including the top header button in `#section-reviews`) opens the review composer if authenticated, or opens/redirects to login with a safe return path if unauthenticated. If the user already reviewed the place, the button reads `"Chỉnh sửa đánh giá"` and opens their existing review for editing.
   - Composer allows: 1–5 star rating, review text (10–2,000 chars), optional companion type (`SOLO`, `COUPLE`, `FAMILY`, `FRIENDS`, `BUSINESS`), up to 5 predefined highlight tags, and up to 4 uploaded photos (signed Cloudinary upload).
   - Delete prompts a confirmation dialog and soft-deletes (`status = 'REMOVED'`, `deleted_at = NOW()`).
3. **Helpful Vote & Report**:
   - Authenticated users can toggle **Helpful** on another user's review without toast noise (inline optimistic counter update with rollback on error).
   - Authenticated users can report inappropriate reviews via `ReportPostDialog` (`POST /api/social/place-reviews/{reviewId}/reports`), flowing into existing `/admin/reviews` moderation.
4. **Truthful UI (No Mock Badges)**:
   - Hardcoded `"Đã lưu trú"` and `"Phản hồi từ chủ cơ sở"` placeholders are completely removed.

### 1.3 Scope Boundaries

| In-Scope | Out-of-Scope |
| --- | --- |
| Enable community review writes in backend/compose/web config (with existing `/admin/reviews` moderation active) | Fake/inferred `"Đã lưu trú"` booking badge without a verified canonical `businessId <-> placeRef` link |
| Fix dead `+ Viết đánh giá` button, unify `#section-reviews` hierarchy, and mount `CommunityReviewsSection` in `/saved` `PlaceDetailModal` | Real Partner reply workflow (requires verified `PartnerBusiness <-> placeRef` mapping in `trip-service`, planned separately) |
| Remove hardcoded `"Đã lưu trú"` and `"Phản hồi từ chủ cơ sở"` blocks | Migrating `ReservationReviewModal` (`localStorage` booking review) until booking entities link to canonical `placeRef` |
| Rating breakdown (`ratingCounts` 1..5), `rating` filter, `sort` (`RECENT`, `HIGHEST`, `LOWEST`, `HELPFUL`), pinned `currentUserReview` | Extracting a separate `review-service` microservice |
| Helpful toggle using `social_reactions` (`target_type = 'PLACE_REVIEW'`) | Threaded user comments/replies under reviews |
| Optional enum `companionType`, allowlisted `highlights` tags, and up to 4 Cloudinary review photos (`place_review_media`) | Arbitrary external image URLs or unmoderated video uploads |
| Relaxing synchronous `PlaceClient.requireCanonical` on public read (`list`) while keeping it strict on `create` | Changing `place-service` Google/ZioMap provider review ownership |

### 1.4 Acceptance Criteria

- [x] **AC-1**: Opening any Place Detail panel (`/explore`, search, map overlay, AI drawer) or `/saved` `PlaceDetailModal` loads TripSense Community Reviews cleanly without failing if `place-service` detail validation is temporarily slow; write operations remain blocked if canonical validation fails.
- [x] **AC-2**: Top `+ Viết đánh giá` button in `#section-reviews` is functional for both signed-in (create/edit) and signed-out (redirect/login prompt) flows.
- [x] **AC-3**: Zero fake `"Đã lưu trú"` badges or fake `"Phản hồi từ chủ cơ sở"` blocks render on review cards.
- [x] **AC-4**: Summary includes `ratingCounts` for 1–5 stars; filtering by star rating (`1..5`) and sorting (`RECENT`, `HIGHEST`, `LOWEST`, `HELPFUL`) return accurate paginated results.
- [x] **AC-5**: Users can select optional `companionType`, up to 5 allowlisted `highlights`, and upload up to 4 images via Cloudinary signed upload; `secureUrl` is strictly validated server-side against configured `res.cloudinary.com/<cloudName>/...`.
- [x] **AC-6**: Users can toggle Helpful on others' reviews (idempotent upsert/delete in `social_reactions`), cannot self-vote Helpful on their own review (`422` / disabled in UI), and counters persist across reloads.
- [x] **AC-7**: Existing optimistic locking (`version`), one-active-review-per-user-place constraint, `ReportPostDialog`, and `/admin/reviews` moderation continue working with backward compatibility.
- [x] **AC-8**: All web UI copy uses `useTranslation()` with 100% key parity across `en.json` and `vi.json`, `npm run i18n:check` passes, and `getSafeErrorMessage` prevents leaking server internals.

---

## 2. Architecture & Service Boundaries

### 2.1 Interaction Flow

```text
[Next.js Web: PlaceDetailContent / PlaceDetailModal]
   |
   +--> GET    /api/social/places/{placeRef}/reviews?page&size&rating&sort
   +--> POST   /api/social/media/upload-signature          (existing Cloudinary signed upload)
   +--> POST   /api/social/places/{placeRef}/reviews       ---> [API Gateway (:8080)] ---> [social-service (:8086)]
   +--> PATCH  /api/social/place-reviews/{reviewId}                                           |-> PostgreSQL (tripsense_social)
   +--> DELETE /api/social/place-reviews/{reviewId}                                           |     - place_reviews
   +--> PUT/DELETE /api/social/place-reviews/{reviewId}/helpful                               |     - place_review_media
   +--> POST   /api/social/place-reviews/{reviewId}/reports                                   |     - social_reactions
                                                                                              |
                                                               (create() sync canonical check) v
                                                                                       [place-service (:8083)]
                                                                                          (MongoDB places)
```

### 2.2 Service Ownership & Guardrails Verification

| Component | Responsibility | Communication |
| --- | --- | --- |
| `apps/web/tripsense` | Unified review section, rating bars, filters, composer, Cloudinary client upload | REST via `apiClient` to Gateway |
| `services/api-gateway` | JWT auth relay, read/write rate limiting (`REVIEW_READS_ROUTE_ID`, `REVIEW_WRITES_ROUTE_ID`) | Spring Cloud Gateway |
| `services/social-service` | Owns `place_reviews`, `place_review_media`, `social_reactions` (`PLACE_REVIEW`), `social_reports` | Spring Boot / PostgreSQL |
| `services/place-service` | Canonical POI metadata (`PlaceClient.requireCanonical` on review creation) & provider reviews | Sync REST on `create()` |

- [x] Public traffic goes through API Gateway.
- [x] `social-service` owns all review tables in `tripsense_social`; no cross-service DB queries or JPA links.
- [x] No cross-service booking/partner tables queried by name matching.

---

## 3. API & Event Contracts

### 3.1 REST Endpoints

| Method | Gateway / Service Path | Auth | Description |
| --- | --- | --- | --- |
| `GET` | `/api/social/places/{placeRef}/reviews?page=0&size=10&rating=&sort=RECENT` | Optional | List published reviews + breakdown summary + `currentUserReview` + viewer helpful state |
| `POST` | `/api/social/places/{placeRef}/reviews` | Required | Create 1 active review per user/place (`companionType`, `highlights`, `media` optional) |
| `PATCH` | `/api/social/place-reviews/{reviewId}` | Required (Owner) | Update rating/content/tags/media with `@Version` conflict detection (`409 REVIEW_STALE`) |
| `DELETE` | `/api/social/place-reviews/{reviewId}` | Required (Owner) | Soft delete own review (`status = 'REMOVED'`, `deleted_at = NOW()`) |
| `PUT` | `/api/social/place-reviews/{reviewId}/helpful` | Required | Idempotently mark review helpful (forbids own review -> `422`) |
| `DELETE` | `/api/social/place-reviews/{reviewId}/helpful` | Required | Idempotently remove helpful mark |
| `POST` | `/api/social/media/upload-signature` | Required | Existing endpoint reused for Cloudinary signed image upload |
| `POST` | `/api/social/place-reviews/{reviewId}/reports` | Required | Existing endpoint reused for abuse reporting |

### 3.2 Updated Request & Response DTOs

```json
// POST / PATCH Request DTO (PlaceReviewRequest)
{
  "rating": 5,
  "content": "View đẹp, nhân viên nhiệt tình, buổi sáng rất yên tĩnh.",
  "companionType": "COUPLE",          // optional: SOLO | COUPLE | FAMILY | FRIENDS | BUSINESS
  "highlights": ["CLEAN", "SCENIC"],    // optional: max 5 allowlisted codes
  "media": [                            // optional: max 4 Cloudinary image items
    {
      "publicId": "tripsense/social/<userId>/abc123",
      "secureUrl": "https://res.cloudinary.com/<cloud>/image/upload/.../abc123.jpg",
      "width": 1200,
      "height": 900
    }
  ],
  "version": 0                          // required on PATCH
}
```

```json
// GET /api/social/places/{placeRef}/reviews Response DTO (ApiResponse<PlaceReviewsResponse>)
{
  "success": true,
  "data": {
    "placeRef": "ChIJ...",
    "summary": {
      "averageRating": 4.6,
      "reviewCount": 14,
      "ratingCounts": { "1": 0, "2": 1, "3": 1, "4": 3, "5": 9 }
    },
    "page": 0,
    "size": 10,
    "totalElements": 14,
    "totalPages": 2,
    "items": [
      {
        "id": "uuid",
        "author": { "userId": "uuid", "displayName": "Minh Anh", "avatarUrl": "https://..." },
        "rating": 5,
        "content": "...",
        "companionType": "COUPLE",
        "highlights": ["CLEAN", "SCENIC"],
        "media": [{ "id": "uuid", "secureUrl": "https://res.cloudinary.com/...", "width": 1200, "height": 900, "sortOrder": 0 }],
        "helpfulCount": 7,
        "markedHelpfulByCurrentUser": true,
        "createdAt": "2026-12-13T10:00:00Z",
        "updatedAt": "2026-12-13T10:00:00Z",
        "version": 0,
        "ownedByCurrentUser": false
      }
    ],
    "currentUserReview": null
  }
}
```

```json
// PUT / DELETE /api/social/place-reviews/{reviewId}/helpful Response DTO
{
  "success": true,
  "data": {
    "reviewId": "uuid",
    "helpfulCount": 8,
    "markedHelpfulByCurrentUser": true
  }
}
```

---

## 4. Data Model & Migrations (`services/social-service`)

### 4.1 Flyway Migration: `V202612131700__expand_place_reviews_experience_and_media.sql`

```sql
ALTER TABLE place_reviews
    ADD COLUMN IF NOT EXISTS companion_type VARCHAR(16),
    ADD COLUMN IF NOT EXISTS highlights JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS helpful_count INTEGER NOT NULL DEFAULT 0;

ALTER TABLE place_reviews
    ADD CONSTRAINT ck_place_reviews_companion_type
        CHECK (companion_type IS NULL OR companion_type IN ('SOLO', 'COUPLE', 'FAMILY', 'FRIENDS', 'BUSINESS')),
    ADD CONSTRAINT ck_place_reviews_helpful_count
        CHECK (helpful_count >= 0);

CREATE TABLE IF NOT EXISTS place_review_media (
    id UUID PRIMARY KEY,
    review_id UUID NOT NULL REFERENCES place_reviews(id) ON DELETE CASCADE,
    public_id VARCHAR(300) NOT NULL,
    secure_url VARCHAR(1024) NOT NULL,
    width INTEGER,
    height INTEGER,
    sort_order SMALLINT NOT NULL DEFAULT 0 CHECK (sort_order BETWEEN 0 AND 3),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS idx_place_review_media_review_order
    ON place_review_media (review_id, sort_order ASC);

CREATE INDEX IF NOT EXISTS idx_place_review_place_helpful
    ON place_reviews (place_ref, helpful_count DESC, created_at DESC)
    WHERE status = 'PUBLISHED' AND deleted_at IS NULL;
```

- **Reactions storage**: Reuse existing `social_reactions` (`target_type = 'PLACE_REVIEW'`, `target_id = review_id`, `user_id`, `reaction_type = 'HELPFUL'`, unique `(user_id, target_type, target_id)`). `place_reviews.helpful_count` acts as a transactionally maintained denormalized counter for fast `SORT=HELPFUL` queries.
- **Rollback strategy**: Additive nullable/defaulted columns (`companion_type`, `highlights`, `helpful_count`) and additive child table `place_review_media` keep existing `/admin/reviews`, reporting, and read queries backward-compatible.

---

## 5. Security & Trust Boundaries

| Risk Area | Mitigation |
| --- | --- |
| **Authentication & Ownership (IDOR)** | `create`, `update`, `delete`, `setHelpful`, `report` derive actor exclusively via `currentUser.requiredUser().id()`. Update/delete keep `requireOwned(...)` pessimistic lock (`404` on foreign IDs). |
| **Self-vote abuse** | `setHelpful` rejects voting on one's own review (`authorUserId.equals(actorId)` -> `422 SELF_VOTE_NOT_ALLOWED`). |
| **Image URL / SSRF / XSS injection** | `media[].secureUrl` MUST pass `https` + host `res.cloudinary.com` + configured `cloudinary.cloud-name` path prefix `/{cloudName}/image/upload/` + non-empty `publicId` belonging to user folder; arbitrary URLs are rejected (`422`). Content remains plain text rendered through JSX only. |
| **Tag & enum tampering** | `companionType` and `highlights` (max 5 unique values) are validated strictly against Java allowlist enums before serialization; frontend renders enum codes via i18n keys. |
| **Rate limiting** | Expand `GatewayRoutesConfig` `REVIEW_WRITES_ROUTE_ID` matcher to include `/api/social/place-reviews/*/helpful` under `reviewWriteRateLimiter` (`authenticatedActorKeyResolver`). |
| **Feature flag control** | Flip default in `services/social-service` dev/compose profile or env config (`COMMUNITY_REVIEWS_WRITE_ENABLED=true`) and `.env.local` (`NEXT_PUBLIC_COMMUNITY_REVIEW_WRITES_ENABLED=true`) while preserving flag override capability for emergency kill-switch. |

---

## 6. Devil's Advocate & Technical Trade-offs

| Concern | Decision & Trade-off |
| --- | --- |
| **`requireCanonical(placeRef)` on `list()`** | Remove synchronous `place-service` HTTP call on read (`list`), keeping regex validation `[A-Za-z0-9._:-]{1,200}` on `list` and keeping strict `places.requireCanonical(placeRef)` fail-closed on `create`. Trade-off: avoids cascading 503 read failures if `place-service` is slow/unreachable while preventing bogus `placeRef` writes. |
| **Denormalized `helpful_count` vs live `COUNT(*)` join** | Maintaining `helpful_count` transactionally with `lockById` + `social_reactions` unique insert/delete enables indexed `ORDER BY helpful_count DESC` sorting without expensive `GROUP BY` scans on every list query. |
| **Why NOT fake `"Đã lưu trú"` or merge `ReservationReviewModal` now** | `PartnerBusiness` / `HotelProperty` in `trip-service` do not store canonical `placeRef` yet. Guessing mapping by name violates [shared-place-templates-and-partner-workspaces.md](./shared-place-templates-and-partner-workspaces.md). Deleting fake UI placeholders keeps TripSense trustworthy; verified-stay linkage waits for canonical partner-to-place linking. |
| **Media updates on `PATCH`** | Replacing the review's `place_review_media` list cleanly on `PATCH` (max 4 items) matches `SocialPostServiceImpl` semantics and respects `@Version` optimistic concurrency. |

---

## 7. Phased Implementation Tasks & Verification

### Phase 1: Backend (`services/social-service`)
1. Add Flyway migration `V202612131700__expand_place_reviews_experience_and_media.sql`.
2. Update `PlaceReview`, create `PlaceReviewMedia` & `PlaceReviewMediaRepository`, add enum validation for `ReviewCompanionType` & `ReviewHighlight`.
3. Update `PlaceReviewRepository` with filtered/sorted queries, rating distribution query (`rating, count`), and atomic/locked `helpfulCount` updates.
4. Update `PlaceReviewService` & `PlaceReviewController` (`list` filtering/sorting + `ratingCounts`, remove `requireCanonical` from `list`, keep on `create`, add `PUT/DELETE /place-reviews/{reviewId}/helpful`, Cloudinary media validation, `helpful_count` batch hydration).
5. Ensure `AdminPlaceReviewService` & `AdminSocialStatsService` stay compatible; update/add unit & integration tests (`PlaceReviewServiceTest`, controller slice tests).

### Phase 2: Gateway & Config (`services/api-gateway`, config)
1. Include `/api/social/place-reviews/*/helpful` in `REVIEW_WRITES_ROUTE_ID` in `GatewayRoutesConfig.java`.
2. Enable write feature flags in compose/app config (`COMMUNITY_REVIEWS_WRITE_ENABLED=true` default or compose env, plus `NEXT_PUBLIC_COMMUNITY_REVIEW_WRITES_ENABLED=true` in web `.env.local` / env docs).

### Phase 3: Web Frontend (`apps/web/tripsense`)
1. Update `features/community-reviews/types.ts` & `community-reviews-api.ts` (`rating`, `sort`, `ratingCounts`, `companionType`, `highlights`, `media`, `toggleHelpfulReview`, Cloudinary upload helper reusing `/api/social/media/upload-signature`).
2. Overhaul `CommunityReviewsSection`:
   - Remove hardcoded `"Đã lưu trú"` and `"Phản hồi từ chủ cơ sở"`.
   - Render 5★→1★ distribution bars, clickable star filter chips, sort selector, pinned own-review card, companion/highlight pills, photo thumbnails + lightbox preview, inline Helpful toggle button, and updated composer modal (stars, text, optional companion type, highlight chips, up to 4 image uploads).
3. Update `PlaceDetailContent` (`#section-reviews`):
   - Connect top `+ Viết đánh giá` button (`onWriteReview` prop/callback or scroll+open composer, or redirect to login if unauthenticated).
   - Organize Community Reviews prominently alongside clearly separated Google/ZioMap reference reviews.
4. Mount `CommunityReviewsSection` inside `PlaceDetailModal` (used on `/saved`).
5. Add complete i18n keys in `src/locales/en.json` and `src/locales/vi.json` (alphabetically sorted, 100% parity).
6. Update & add Vitest component/API tests.

### Verification Commands
- Backend (`social-service`, `api-gateway`):
  - `cd services/social-service && mvn test`
  - `cd services/api-gateway && mvn test`
- Frontend (`apps/web/tripsense`):
  - `cd apps/web/tripsense && npm run i18n:check`
  - `cd apps/web/tripsense && npm test`
  - `cd apps/web/tripsense && npm run lint`

### Completion & Verification Record (2026-12-13)
- `mvn -f services/social-service/pom.xml test`: 153 tests run, 0 failures, 0 errors (including updated `PlaceReviewServiceTest`).
- `mvn -f services/api-gateway/pom.xml test`: 16 tests run, 0 failures, 0 errors.
- `npm --prefix apps/web/tripsense test`: 144 test files / 732 tests passed (0 failed, including `community-reviews-api.test.ts` and `community-review-card.test.tsx`).
- `npm --prefix apps/web/tripsense run i18n:check` & `npm --prefix apps/web/tripsense run type-check`: passed (0 errors).
- `npx eslint` on changed review files: 0 errors, 0 warnings in `community-reviews/` and `place-detail-modal.tsx` (1 pre-existing warning in `place-detail-content.tsx` at `setFailedUrls`).

---

## Human Approval Gate

Approved and implemented on branch `fix/reviewcommunity`.

