# Feature Index

Track every feature that enters the multi-agent workflow.

| Feature | Status | Affected Services | Documentation |
| --- | --- | --- | --- |
| `ai-planner-weather-aware-itinerary` | IMPLEMENTING; Phase 1–3 xong, chờ test local | `services/ai-service` (không đổi gateway, DB, web, mobile) | [Docs](./ai-planner-weather-aware-itinerary.md) |
| `trip-expense-budget-comments-and-finalization` | IMPLEMENTING | `services/trip-service`, `apps/web/tripsense`; route Gateway hiện có | [Docs](./trip-expense-budget-comments-and-finalization.md) |
| `community-reviews-overhaul` | DONE | `services/social-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./community-reviews-overhaul.md) |
| `ai-chatbot-domain-guardrail-and-rate-limit` | DONE | `services/ai-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./ai-chatbot-domain-guardrail-and-rate-limit.md) |
| `ai-prompt-handoff-and-trip-chat-dispatch` | DONE | `apps/web/tripsense` (không đổi backend) | [Docs](./ai-prompt-handoff-and-trip-chat-dispatch.md) |
| `trip-booking-ownership-and-matching` | DONE | `services/trip-service`, `apps/web/tripsense` | [Docs](./trip-booking-ownership-and-matching.md) |
| `trip-create-ideas-bookings-ui-polish` | DONE | `apps/web/tripsense` (không đổi backend) | [Docs](./trip-create-ideas-bookings-ui-polish.md) |
| `trip-expense-splitting` | IMPLEMENTING; MVP Phase 1–3 đã kiểm PostgreSQL/Redis/Flyway, web và Docker local; các pha mở rộng theo tài liệu riêng | `services/trip-service`, `apps/web/tripsense`; Gateway không đổi | [Docs](./trip-expense-splitting.md) |
| `mapvina-key-validation-and-auto-rotation` | DONE | `services/place-service` | [Docs](./mapvina-key-validation-and-auto-rotation.md) |
| `itinerary-place-photos-and-map-pins` | APPROVED; đã viết xong, chờ kiểm trên dữ liệu thật | `apps/mobile/tripsense`, `apps/web/tripsense` (không đổi backend) | [Docs](./itinerary-place-photos-and-map-pins.md) |
| `live-map-realtime-and-reroute` | APPROVED | `apps/mobile/tripsense`, `apps/web/tripsense`, `trip-service`, `place-service` | [Docs](./live-map-realtime-and-reroute.md) |
| `mobile-planner-itinerary-preview` | APPROVED | `apps/mobile/tripsense` | [Docs](./mobile-planner-itinerary-preview.md) |
| `ai-chat-edit-draft-before-save` | APPROVED | `services/ai-service`, `apps/mobile/tripsense` | [Docs](./ai-chat-edit-draft-before-save.md) |
| `live-map-meetup-confirm` | APPROVED | `services/trip-service`, `apps/mobile/tripsense`, `apps/web/tripsense` | [Docs](./live-map-meetup-confirm.md) |
| `ai-chat-multilingual-response-and-locale` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-chat-multilingual-response-and-locale.md) |
| `group-live-location` | APPROVED; Phase 1 (`trip-service`) và Phase 2 (`place-service`) xong; Phase 3 (web) và Phase 4–5 (mobile) xong, chờ chạy thử cục bộ | `services/trip-service`, `services/place-service`, `apps/web/tripsense`, `apps/mobile/tripsense` (Phase 6 thêm `services/social-service`); không đụng `services/ai-service` | [Docs](./group-live-location.md) |
| `group-live-routes` | APPROVED; Phase 1 (`place-service`) và Phase 2 (`trip-service`) xong; Phase 3 (web), Phase 4 (mobile) và Phase 6 (tìm địa chỉ cho cờ, `place-service` thêm 2 endpoint mới) xong, chờ chạy thử cục bộ | `services/place-service`, `services/trip-service`, `apps/web/tripsense`, `apps/mobile/tripsense` (chỉ thêm file mới, không đổi hợp đồng cũ); không đụng `services/ai-service` | [Docs](./group-live-routes.md) |
| `trip-partner-restaurants-and-dining-ux` | DONE | `services/trip-service`, `services/ai-service`, `apps/web/tripsense` | [Docs](./trip-partner-restaurants-and-dining-ux.md) |
| `trip-partner-stays-and-rentals-recommendations` | DONE | `services/trip-service`, `services/ai-service`, `apps/web/tripsense` | [Docs](./trip-partner-stays-and-rentals-recommendations.md) |
| `trip-detail-ui-ux-overhaul` | DONE | `apps/web/tripsense` | [Docs](./trip-detail-ui-ux-overhaul.md) |
| `itinerary-item-comments-and-reactions` | DONE | `services/trip-service`, `apps/web/tripsense` | [Docs](./itinerary-item-comments-and-reactions.md) |
| `trip-detail-user-name-and-bookable-stays` | DONE | `apps/web/tripsense`, `services/user-service`, `services/trip-service` | [Docs](./trip-detail-user-name-and-bookable-stays.md) |
| `recommendation-feedback-batching-and-deduplication` | IMPLEMENTING; code and automated checks complete, manual before/after evidence pending | `services/recommendation-service`, `apps/web/tripsense`, `services/api-gateway`; Recommendation PostgreSQL | [Docs](./recommendation-feedback-batching-and-deduplication.md) |
| `recommendation-indexing-before-after-demo` | WAITING_FOR_APPROVAL | `services/place-service`, `services/recommendation-service`; local benchmark/demo tooling | [Docs](./recommendation-indexing-before-after-demo.md) |
| `hotel-request-confirm-without-payos` | DONE | `services/trip-service`, `apps/web/tripsense` | [Docs](./hotel-request-confirm-without-payos.md) |
| `ai-proposal-suggested-places-and-trip-ideas` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-proposal-suggested-places-and-trip-ideas.md) |
| `ai-itinerary-granular-updates-and-stay-display` | DONE | `services/trip-service`, `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-itinerary-granular-updates-and-stay-display.md) |
| `mindtrip-trip-detail-itinerary-and-time-ordering` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/ai-service` | [Docs](./mindtrip-trip-detail-itinerary-and-time-ordering.md) |
| `admin-reviews-and-trips-management` | DONE | `services/social-service`, `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./admin-reviews-and-trips-management.md) |
| `admin-user-management` | DONE | `services/user-service`, `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./admin-user-management.md) |
| `admin-deep-behavioral-analytics` | DONE | `services/recommendation-service`, `services/context-service`, `services/ai-service`, `services/trip-service`, `apps/web/tripsense` | [Docs](./admin-deep-behavioral-analytics.md) |
| `admin-platform-analytics` | DONE | `services/trip-service`, `services/user-service`, `services/social-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./admin-platform-analytics.md) |
| `ai-chat-streaming-ux-and-place-detail-drawer` | DONE | `apps/web/tripsense`, `services/ai-service`, `services/api-gateway` | [Docs](./ai-chat-streaming-ux-and-place-detail-drawer.md) |
| `ai-chat-response-spinner-and-ziomap-panel` | DONE | `apps/web/tripsense`, `services/ai-service` | [Docs](./ai-chat-response-spinner-and-ziomap-panel.md) |
| `ai-chat-group3-refinement-and-golden-eval` | DONE | `apps/web/tripsense`, `services/ai-service` | [Docs](./ai-chat-group3-refinement-and-golden-eval.md) |
| `ai-chat-group2-latency-and-prefetch` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-chat-group2-latency-and-prefetch.md) |
| `ai-chat-group1-quality-and-grounding` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-chat-group1-quality-and-grounding.md) |
| `service-rental-discovery-and-quick-booking` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/api-gateway` | [Docs](./service-rental-discovery-and-quick-booking.md) |
| `booking-activity-badges-and-smart-focus` | DONE | `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./booking-activity-badges-and-smart-focus.md) |
| `generic-travel-rental-and-services` | DONE | `services/trip-service`, `services/social-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./generic-travel-rental-and-services.md) |
| `semantic-trip-candidates-and-batch-photo-pipeline` | DONE | `services/ai-service`, `services/place-service`, `services/recommendation-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./semantic-trip-candidates-and-batch-photo-pipeline.md) |
| `mobile-user-app` | IMPLEMENTING (Phase 0–1 done) | `apps/mobile/tripsense` | [Docs](./mobile-user-app.md) |
| `restaurant-reservation-flow-refactor` | DONE | `services/trip-service`, `services/social-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./restaurant-reservation-flow-refactor.md) |
| `in-chat-reservation-offer` | DONE | `services/social-service`, `services/trip-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./in-chat-reservation-offer.md) |
| `admin-place-map-reverse-geocoding` | IMPLEMENTING; local CI regression suites pass, CI rerun and live provider acceptance pending | `apps/web/tripsense`, `services/api-gateway`, `services/place-service` | [Docs](./admin-place-map-reverse-geocoding.md) |
| `admin-shared-place-catalog-crud` | IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/place-service`, `services/recommendation-service` | [Docs](./admin-shared-place-catalog-crud.md) |
| `onboarding-daily-budget-recommendations` | DONE | `apps/web/tripsense`, `services/context-service`, `services/place-service`, `services/recommendation-service` | [Docs](./onboarding-daily-budget-recommendations.md) |
| `ai-curated-place-recommendations` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-curated-place-recommendations.md) |
| `observed-history-unattributed-latency` | IMPLEMENTING; diagnosis code + 231 tests complete, runtime cause identification pending | `services/recommendation-service`; local analyzer | [Docs](./observed-history-unattributed-latency.md) |
| `ai-chat-dynamic-title-generation` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./ai-chat-dynamic-title-generation.md) |
| `ai-itinerary-lifecycle-tools` | DONE | `services/ai-service`, `services/trip-service`, `apps/web/tripsense` | [Docs](./ai-itinerary-lifecycle-tools.md) |
| `attraction-inventory-audit-and-preview` | IMPLEMENTING; revision 3 primaryType code + 349 tests complete, live acceptance pending; earlier tooling superseded | `services/place-service`, `services/recommendation-service` | [Docs](./attraction-inventory-audit-and-preview.md) |
| `ai-planner-unspecified-traveler-count` | DONE | `apps/web/tripsense`, `services/ai-service`, `services/trip-service` | [Docs](./ai-planner-unspecified-traveler-count.md) |
| `ai-planner-flexible-date-retention` | DONE | `apps/web/tripsense`, `services/ai-service`, `services/trip-service` | [Docs](./ai-planner-flexible-date-retention.md) |
| `financial-flow-and-withdrawals` | APPROVED | `services/trip-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./financial-flow-and-withdrawals.md) |
| `explore-for-you-category-sections` | IMPLEMENTING; code and automated checks complete, local acceptance pending | `services/recommendation-service`, `services/place-service`, `apps/web/tripsense`; Gateway diagnostics | [Docs](./explore-for-you-category-sections.md) |
| `context-shared-upstash-diagnostics` | DONE | `services/context-service`, local scripts and gitignored config | [Docs](./context-shared-upstash-diagnostics.md) |
| `observed-history-signal-quality` | DONE | `services/recommendation-service`; Compose config passthrough | [Docs](./observed-history-signal-quality.md) |
| `observed-history-diagnostics` | DONE | `services/recommendation-service`; local log analyzer | [Docs](./observed-history-diagnostics.md) |
| `context-preferences-demand-cache` | DONE | `services/context-service`, dedicated Context Redis cache, prod Compose | [Docs](./context-preferences-demand-cache.md) |
| `context-owned-personalization` | DONE | `services/recommendation-service`, `services/ai-service`; `services/context-service` contract tests | [Docs](./context-owned-personalization.md) |
| `explore-parallel-local-hybrid-retrieval` | DONE | `services/recommendation-service` | [Docs](./explore-parallel-local-hybrid-retrieval.md) |
| `explore-local-candidate-refresh-policy` | DONE | `services/recommendation-service`; `services/place-service` regression tests | [Docs](./explore-local-candidate-refresh-policy.md) |
| `group-c-product-expansion` | IMPLEMENTED | `services/trip-service`, `apps/web/tripsense`; identity remains in `user-service` | [Docs](./group-c-product-expansion.md) |
| `partner-cleanup-and-unified-subscription-redesign` | DONE | `services/trip-service`, `apps/web/tripsense`, `services/api-gateway`, `services/ai-service` | [Docs](./partner-cleanup-and-unified-subscription-redesign.md) |
| `partner-subscription-model` | SUPERSEDED | `services/trip-service`, `apps/web/tripsense`, `services/api-gateway`, `services/ai-service` | [Docs](./partner-subscription-model.md) |
| `restaurant-booking-availability-engine` | SUPERSEDED (by subscription model) | `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./restaurant-booking-availability-engine.md) |
| `partner-analytics` | IMPLEMENTING | `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./partner-analytics.md) |
| `hotel-live-place-photos` | DONE | `apps/web/tripsense`, existing `services/place-service` and `services/api-gateway` | [Docs](./hotel-live-place-photos.md) |
| `durable-verified-place-media-coverage` | IMPLEMENTING; code and automated checks complete, live Cloudinary/provider-rights acceptance pending | `services/place-service`, `services/api-gateway`, `services/recommendation-service`, `apps/web/tripsense`; Cloudinary-compatible storage | [Docs](./durable-verified-place-media-coverage.md) |
| `partner-hotel-checkin-ampm` | IMPLEMENTING | `apps/web/tripsense`; existing hotel property API contracts | [Docs](./partner-hotel-checkin-ampm.md) |
| `restaurant-booking-realtime-notifications` | DONE | `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./restaurant-booking-realtime-notifications.md) |
| `admin-system-logs` | WAITING_FOR_APPROVAL | `apps/web/tripsense`, `services/api-gateway`, deployment observability configuration | [Docs](./admin-system-logs.md) |
| `group-b-feature-completion` | IMPLEMENTED | `apps/web/tripsense`, `services/trip-service`, `services/social-service` | [Docs](./group-b-feature-completion.md) |
| `trip-export-pdf-ics` | IMPLEMENTED | `apps/web/tripsense` | [Docs](./trip-export-pdf-ics.md) |
| `unified-notification-center` | IMPLEMENTED | `apps/web/tripsense`, `services/trip-service`, `services/social-service` | [Docs](./unified-notification-center.md) |
| `hotel-booking-vouchers` | IMPLEMENTED | `services/trip-service`, `apps/web/tripsense` | [Docs](./hotel-booking-vouchers.md) |
| `group-a-product-completion` | IMPLEMENTED | `apps/web/tripsense`, existing social/trip/user/place/context/AI services and Gateway | [Docs](./group-a-product-completion.md) |
| `shared-place-templates-and-partner-workspaces` | DONE | `apps/web/tripsense`, `services/trip-service`; existing Gateway routes | [Docs](./shared-place-templates-and-partner-workspaces.md) |
| `hotel-payos-payment` | IMPLEMENTED | `services/trip-service`, `apps/web/tripsense`; existing Gateway routes | [Docs](./hotel-payos-payment.md) |
| `hotel-demo-commerce-and-pr66-remediation` | DONE | `services/trip-service`, `apps/web/tripsense`; existing Gateway routes | [Docs](./hotel-demo-commerce-and-pr66-remediation.md) |
| `ai-service-dynamic-gemini-key-pool` | DONE | `services/ai-service`, `services/place-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./ai-service-dynamic-gemini-key-pool.md) |
| `ai-conversational-trip-intake-auto-commit` | IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/ai-service`, `services/trip-service`, `services/place-service` | [Docs](./ai-conversational-trip-intake-auto-commit.md) |
| `ai-chat-explicit-prompt-trip-linking` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/ai-service` | [Docs](./ai-chat-explicit-prompt-trip-linking.md) |
| `ai-chat-mindtrip-experience-enhancement` | DONE | `apps/web/tripsense`, `services/ai-service`, `services/trip-service` | [Docs](./ai-chat-mindtrip-experience-enhancement.md) |
| `ai-chat-trip-aware-rich-itinerary` | IMPLEMENTING | `apps/web/tripsense`, `services/ai-service-v2`, `services/trip-service`, `services/api-gateway` | [Docs](./ai-chat-trip-aware-rich-itinerary.md) |
| `ai-planner-trip-detail-panel` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/ai-service-v2`, `services/api-gateway` | [Docs](./ai-planner-trip-detail-panel.md) |
| `ai-v2-mindtrip-sidebar-drawer` | IMPLEMENTING | `apps/web/tripsense`, `services/ai-service-v2` | [Docs](./ai-v2-mindtrip-sidebar-drawer.md) |
| `ai-service-v2` | DONE | `services/ai-service-v2`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./ai-service-v2.md) |
| `save-add-place-and-community-reviews` | APPROVED; IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/place-service`, `services/trip-service`, `services/social-service`, `services/user-service` | [Docs](./save-add-place-and-community-reviews.md) |
| `user-personalization-settings` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/context-service`, `services/recommendation-service` | [Docs](./user-personalization-settings.md) |
| `explore-category-discovery-and-pagination` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/place-service`, `services/recommendation-service` | [Docs](./explore-category-discovery-and-pagination.md) |
| `place-batch-enrichment-and-ziomap-settings` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/place-service`, `services/recommendation-service` | [Docs](./place-batch-enrichment-and-ziomap-settings.md) |
| `provider-api-key-management` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/place-service` | [Docs](./provider-api-key-management.md) |
| `explore-for-you-personalized-recommendations` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/recommendation-service`, `services/context-service`, `services/place-service` | [Docs](./explore-for-you-personalized-recommendations.md) |
| `mindtrip-explore-experience-redesign` | DONE | `apps/web/tripsense` | [Docs](./mindtrip-explore-experience-redesign.md) |
| `explore-search-autocomplete-dropdown` | DONE | `apps/web/tripsense` | [Docs](./explore-search-autocomplete-dropdown.md) |
| `place-detail-map-overlay` | DONE | `apps/web/tripsense` | [Docs](./place-detail-map-overlay.md) |
| `partner-location-autocomplete` | DONE | `apps/web/tripsense`; existing Gateway/Place APIs | [Docs](./partner-location-autocomplete.md) |
| `partner-autocomplete-search-fallback` | WAITING_FOR_APPROVAL | `services/place-service`, `apps/web/tripsense`; existing API Gateway route | [Docs](./partner-autocomplete-search-fallback.md) |
| `partner-services-hub-navigation` | DONE | `apps/web/tripsense`; existing Trip Service APIs | [Docs](./partner-services-hub-navigation.md) |
| `restaurant-menu-dish-photos` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/api-gateway`, Cloudinary | [Docs](./restaurant-menu-dish-photos.md) |
| `partner-onboarding-and-business-approval` | DONE | `services/user-service`, `services/trip-service` (partner/hotel/guide), `services/social-service` (Community), `services/mail-service`, `services/api-gateway`, `services/ai-service`, `apps/web/tripsense` | [Docs — onboarding, Community guide promotion & inquiries](./partner-onboarding-and-business-approval.md) |
| `partner-approved-profile-update` | IMPLEMENTING | `apps/web/tripsense`, existing `services/trip-service`, existing `services/api-gateway` | [Docs](./partner-approved-profile-update.md) |
| `hotel-management-and-booking` | SUPERSEDED; IMPLEMENTATION PAUSED | Inventory/hold invariants retained; Partner plan replaces onboarding/approval and extends fulfilment/support | [Docs](./hotel-management-and-booking.md) |
| `hotel-availability-and-ota-redirect` | SUPERSEDED | External OTA integration deferred; first-party inventory is current direction | [Docs](./hotel-availability-and-ota-redirect.md) |
| `web-control-sizing-system` | DONE | `apps/web/tripsense` | [Docs](./web-control-sizing-system.md) |
| `web-typography-system` | DONE | `apps/web/tripsense` | [Docs](./web-typography-system.md) |
| `place-search-embedding-sync` | DONE | `services/place-service`, `services/recommendation-service` | [Docs](./place-search-embedding-sync.md) |
| `durable-place-recommendation-indexing` | IMPLEMENTING; core flow + 423 regression tests complete, operational metrics pending | `services/place-service`, `services/recommendation-service`, Place MongoDB, Qdrant | [Docs](./durable-place-recommendation-indexing.md) |
| `recommendation-decision-intelligence` | IMPLEMENTING | `services/recommendation-service`, `services/ai-service`, `services/place-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./recommendation-decision-intelligence.md) |
| `evidence-aware-recommendation-ranking` | DONE | `services/place-service`, `services/recommendation-service`, `services/ai-service`, `apps/web/tripsense` | [Docs](./evidence-aware-recommendation-ranking.md) |
| `recommendation-engine-v2` | DONE | `services/recommendation-service`, `services/place-service`, `services/context-service`, `services/trip-service`, `services/user-service`, `services/api-gateway`, `services/ai-service` | [Docs](./recommendation-engine-v2.md) |
| `adaptive-ai-travel-chat-redesign` | DONE | `services/ai-service`, `services/place-service`, `apps/web/tripsense` | [Docs](./adaptive-ai-travel-chat-redesign.md) |
| `live-ai-agent-activity-stream` | DONE | `services/ai-service`, `apps/web/tripsense` | [Docs](./live-ai-agent-activity-stream.md) |
| `agentic-place-discovery-ingestion` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/ai-service`, `services/place-service` | [Docs](./agentic-place-discovery-ingestion.md) |
| `ai-chat-travel-platform` | APPROVED; IMPLEMENTING B–E AND RICH ITINERARY; PHOTO MODAL LOCAL TRIAL APPROVED, PRODUCTION DISPLAY GATED; SHARED PHOTO PERSISTENCE WAITING FOR APPROVAL | `apps/web/tripsense`, `services/api-gateway`, `services/ai-service`, `services/place-service`, `services/trip-service`, `services/user-service` | [Docs](./ai-native-travel-platform-plan.md) |
| `chat-to-trip-handoff` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/trip-service` | [Docs](./chat-to-trip-handoff.md) |
| `logout-management` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/user-service` | [Docs](./logout-management/index.md) |
| `manage-trip-itinerary` | IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/trip-service`, `services/place-service`, `services/ai-service`, `services/user-service` | [Docs](./manage-trip-itinerary/index.md) |
| `places-maps-integration` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/place-service` | [Docs](./places-maps-integration/index.md) |
| `social-post-management` | DONE | `apps/web/tripsense`, `services/social-service`, `services/api-gateway`, `services/user-service` (profile snapshot) | [Docs](./social-post-management/index.md) |
| `trip-sharing` | IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/social-service`, `services/trip-service` | [Docs](./trip-sharing/index.md) |
| `facebook-trip-sharing` | DONE | `apps/web/tripsense` | [Docs](./facebook-trip-sharing.md) |
| `trip-collaboration` | IMPLEMENTING | `apps/web/tripsense`, `services/api-gateway`, `services/trip-service` | [Docs](./trip-collaboration.md) |
| `collaborative-itinerary-editing` | APPROVED | `apps/web/tripsense`, `services/api-gateway`, `services/trip-service` | [Docs](./collaborative-itinerary-editing.md) |
| `community-experience-redesign` | IMPLEMENTING | `apps/web/tripsense`, `services/social-service`, `services/trip-service`, `services/api-gateway` | [Docs](./community-experience-redesign/index.md) |
| `community-trip-sharing-depth-v2` | IMPLEMENTING; frontend checks pass, backend Maven and manual acceptance pending | `apps/web/tripsense`, `services/social-service`, `services/trip-service`, `services/api-gateway` | [Docs](./community-trip-sharing-depth-v2.md) |
| `community-discovery-rail` | APPROVED | `apps/web/tripsense`, `services/social-service`, `services/user-service`, `services/trip-service`, `services/api-gateway`; future `context-service` | [Docs](./community-discovery-rail/index.md) |
| `mobile-social-login` | IMPLEMENTING | `apps/mobile/tripsense`, `services/user-service` | [Docs](./mobile-social-login.md) |
| `google-oauth-login` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/user-service` | [Docs](./google-oauth-login/index.md) |
| `ai-personalization-onboarding` | APPROVED | `apps/web/tripsense`, `services/user-service`, `services/place-service`, `services/context-service`, `services/ai-service`, `services/api-gateway` | [Docs](./ai-personalization-onboarding/index.md) |
| `user-chat` | DONE | `apps/web/tripsense`, `services/api-gateway`, `services/social-service`, `services/user-service` | [Docs](./user-chat.md) |
| `community-creator-discovery` | DONE | `services/social-service`, `services/user-service`, `apps/web/tripsense` | [Docs](./community-creator-discovery.md) |
| `community-trending-destinations` | DONE | `services/social-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./community-trending-destinations.md) |
| `auth-token-cleanup-cronjob` | DONE | `services/user-service` | [Docs](./auth-token-cleanup-cronjob.md) |
| `community-destination-weather` | DONE | `services/social-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./community-destination-weather.md) |
| `chat-notifications-and-unread-badge` | DONE | `services/social-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./chat-notifications-and-unread-badge.md) |
| `profile-password-management` | WAITING_FOR_APPROVAL | `apps/web/tripsense`, `services/user-service`, `services/mail-service` | [Docs](./profile-password-management.md) |
| `mindtrip-trip-creation-handoff` | APPROVED | `apps/web/tripsense`, `services/trip-service`, `services/ai-service` | [Docs](./mindtrip-trip-creation-handoff.md) |
| `restaurant-menu-ai-extraction-and-reservation-integration` | IMPLEMENTED | `apps/web/tripsense`, `services/trip-service`, `services/ai-service`, `services/api-gateway` | [Docs](./restaurant-menu-ai-extraction-and-reservation-integration.md) |
| `place-permanent-photo-storage` | DONE | `services/place-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./place-permanent-photo-storage.md) |
| `partner-service-first-onboarding-and-subscription-flow` | DONE | `apps/web/tripsense`, `services/trip-service`, `services/api-gateway` | [Docs](./partner-service-first-onboarding-and-subscription-flow.md) |
| `unified-hotel-restaurant-reservation-experience` | DONE | `services/trip-service`, `apps/web/tripsense`, `services/api-gateway` | [Docs](./unified-hotel-restaurant-reservation-experience.md) |
| `google-analytics-integration` | DONE | `apps/web/tripsense`, `apps/mobile/tripsense` | [Docs](./google-analytics-integration.md) |
| `admin-unified-finance-dashboard` | DONE | `services/trip-service`, `services/api-gateway`, `apps/web/tripsense` | [Docs](./admin-unified-finance-dashboard.md) |
| `mobile-audit-backend-fixes` | WAITING_FOR_APPROVAL | `services/api-gateway`, `services/social-service`, `services/place-service` | [Docs](./mobile-audit-backend-fixes.md) |

## Statuses

- `DRAFT`: feature request captured but not reviewed.
- `WAITING_FOR_APPROVAL`: final single-file plan is ready in `docs/features/<feature-name>.md` and blocked on human approval.
- `APPROVED`: human approved the plan (`STATUS: APPROVED`).
- `IMPLEMENTING`: approved implementation is in progress.
- `DONE`: implementation, tests, review, and docs are complete.
- `SUPERSEDED`: a newer feature plan replaces this scope; retained for reference, not authorization to implement.

## Template

- New features should use the unified single-file template: [docs/features/_template/feature-plan-template.md](./_template/feature-plan-template.md).

## Related

- [Feature Planning Workflow](../workflows/multi-agent-feature-workflow.md)
- [TripSense Architecture](../architecture/tripsense-architecture.md)
