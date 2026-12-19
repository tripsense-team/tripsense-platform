# Backend issues found during the mobile audit

Found while running the mobile app (branch `update-ui`) against the local Docker stack.
The mobile app needs no change for any of these. Status of every item: **open**.

## 1. `GET /api/social/me/saved-posts` returns 500

- Service: `social-service`
- File: `services/social-service/src/main/java/fu/tripsense/socialservice/repository/SocialPostSaveRepository.java:42`
- Symptom: the "Bài viết đã lưu" screen on mobile shows an error state.
- Cause: the JPQL has `(:beforeCreatedAt is null or s.createdAt < :beforeCreatedAt ...)`. On the first page the cursor is null, and Postgres cannot infer the parameter type (`could not determine data type of parameter $3`, SQLState 42P18).
- Fix options: cast the parameter (`cast(:beforeCreatedAt as timestamp)`), or split into two queries (first page without cursor, next pages with cursor).
- Likely also broken in production, since it runs the same code.
- Check: save a trip-share post, call the endpoint with no cursor, expect 200. Add a repository test for the null-cursor case.

## 2. `GET /api/me/partner-support-cases` returns 404 through the gateway

- Service: `api-gateway`
- File: `services/api-gateway/src/main/java/fu/tripsense/apigateway/GatewayRoutesConfig.java:342`
- Symptom: "Yêu cầu hỗ trợ của tôi" shows "Không tìm thấy nội dung".
- Cause: the trip-service route lists `/api/partner-support-cases/**` but not `/api/me/partner-support-cases`. The endpoint exists in `PartnerSupportCaseController.java:35`.
- Fix: add `/api/me/partner-support-cases/**` to the same route, then check the route-level auth rules match the other `/api/me/**` routes.

## 3. Posting fails with 503 when Cloudinary is not configured, even for text-only posts

- Service: `social-service`
- File: `services/social-service/src/main/java/fu/tripsense/socialservice/service/impl/SocialPostServiceImpl.java:955` and `:1207`
- Symptom: every post and trip share returns `503 UPLOAD_UNAVAILABLE` ("Media upload is not configured"). Mobile shows the generic "Hệ thống đang gặp sự cố".
- Cause: `validateMedia` rejects when `cloudName` is blank before it checks whether the request has any media.
- Fix: only require Cloudinary config when the request contains media. Text posts and trip shares without media should not depend on it.
- Production: `deploy/docker-compose.prod.yml` requires `CLOUDINARY_CLOUD_NAME` for social-service, so it is probably set. Confirm the value on the VPS is real and not a placeholder.
- Local workaround used: placeholder `CLOUDINARY_*` values in the gitignored `env/.env`. Image upload still needs real keys.

## 4. Saved normal posts never appear in "Bài viết đã lưu" (to confirm)

- `savePost` accepts any viewable post and the mobile feed shows the bookmark on text posts, but `savedPosts` lists only `TRIP_SHARE` posts.
- Result: saving a text post succeeds, then the post is missing from the saved list.
- Decide the intended behaviour with product (list all saved posts, or hide the bookmark on non-trip posts), then align backend and mobile. Not tested against the web app.

## Smaller notes (not backend bugs)

- Mobile does not guard against non-http image URLs; a seeded post with `javascript:alert(1)` as an image URL makes `CachedNetworkImage` throw. Harmless but worth filtering in the mobile image widget.
- No account deletion feature exists (App Store guideline 5.1.1(v)). Needs a backend endpoint plus a mobile screen.
- Local seed data ("HDV mẫu … hư cấu để test", duplicate rental items) should not reach production.
