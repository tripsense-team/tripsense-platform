# Share a trip on Facebook

`STATUS: DONE`

The original App ID integration is complete. The user approved the amendment on 2026-12-19.

- Date 2026-12-18
- Owner and change scope — `apps/web/tripsense`
- Related plans — [Trip sharing](./trip-sharing/index.md) and [Community trip sharing](./community-trip-sharing-depth-v2.md)

## 1. Goal and acceptance criteria

A traveler can open Facebook’s composer in one click from a published public trip post. Facebook handles login, audience, commentary and final confirmation. Closing the dialog leaves TripSense unchanged.

- Add a visible, keyboard-accessible “Chia sẻ lên Facebook” / “Share on Facebook” action next to the existing share control on public trip cards and post details. Preserve native share and copy. Show the same action on successful public publication using the returned post ID, even if the composer closes.
- From My Trips, preserve the existing Share trip route to the Community composer. First-time publication requires explicit confirmation of the Community audience. Never create a post or change visibility just to launch Facebook.
- Require an actual saved post with a valid UUID, type TRIP_SHARE, visibility PUBLIC and a trip summary. Hide for missing fields, mocks, private, unlisted, removed or non-trip posts. No native Flutter changes in this phase.
- Recipients open the existing Community permalink. Signed-out visitors sign in and return to the post. Preview content is generic TripSense branding. No automatic Facebook publication or post-success claim.

## 2. Architecture and boundaries

`TripManagementView.handleShareTrip` opens `/community?composer=trip&tripId=…`. `PostComposer` publishes through the social repository. `PostActionsBar` currently receives a post ID and uses the system share sheet or clipboard. Pass the eligibility fields from the parent, sharing one URL builder and action across surfaces.

The Next.js main layout redirects anonymous users to sign-in. `SocialPostServiceImpl.requireViewablePost` returns 404 for anonymous TRIP_SHARE reads, including PUBLIC. Keep both checks. Place static Open Graph metadata on the direct post route via a server wrapper or layout around its client component. Emit generic title, description, public brand image and canonical post URL in initial HTML. Never fetch private data for crawlers.

## 3. Contracts and integration

| Operation | Contract |
| --- | --- |
| Existing Community publication | Authenticated POST /api/social/trip-shares via Gateway using the existing composer and idempotency handling. Read data.id, data.type, data.visibility and data.trip from the successful response. No second write. |
| Existing recipient read | GET /api/social/posts/{postId} via Gateway with the recipient session. Existing ApiResponse<SocialPostResponse> or unavailable state. |
| Facebook | GET https://www.facebook.com/dialog/share with app_id, display=popup, href and redirect_uri per [Meta Share Dialog](https://developers.facebook.com/documentation/sharing/reference/share-dialog). Use URLSearchParams and encode once. |

Build href as `{publicOrigin}/community/posts/{postId}`. For the App ID path use a fixed registered HTTPS return URL at `{publicOrigin}/`. Configure the public site origin in `NEXT_PUBLIC_SITE_URL` at build time. The numeric `NEXT_PUBLIC_FACEBOOK_APP_ID` is optional. Without it use the link sharer described below. Validate HTTPS origin without credentials, query, fragment or subpath. Reject local, private and untrusted origins. Disable Facebook when unconfigured and keep existing sharing available. Open a native link in a new browsing context with noopener and noreferrer on the click itself. No SDK, access token, custom callback, Kafka event or new TripSense API.

## 4. Persistence and rollback

Social Service retains publication ownership. Trip Service retains source itineraries. No schema, migration, index or transaction changes. Disable both sharing paths by removing NEXT_PUBLIC_SITE_URL and rebuilding. Existing links retain their normal access controls.

## 5. Security and failure handling

Send only the permalink to Facebook alongside required dialog settings. Exclude query strings, invite tokens, trip IDs, itinerary, author, captions and exact dates. Never include a Meta secret. Do not preload third-party scripts. Keep authorization server-side on each read. If visibility changes after rendering, the recipient gets the current authorized view or a safe unavailable state. External links may persist. Never imply revocation clears Facebook caches.

If navigation is blocked, keep copy-link available. Cancellation and redirects do not prove a post was published. Use social namespace EN/VI parity and sanitized messages without raw errors, credentials or full URL logging. Only accept internal return paths through the existing sign-in flow.

## 6. Trade-offs

A generic preview preserves the current login boundary for previously published trips. Trip-specific Facebook previews or guest itinerary access would require separately approved disclosure rules. The dedicated action avoids the OS share sheet choosing the destination. End-to-end verification requires public HTTPS serving the same posts. Only the Share Dialog path requires a Meta app.

## 7. Implementation and verification after approval

1. Add configuration, example values, URL builder, eligibility tests and static metadata. Verify escaped parameters, invalid IDs, private or missing origins and absence of sensitive metadata.
2. Wire the action into publication success, cards and detail. Test one click opens the expected URL without another POST, all excluded cases, keyboard interaction, copy fallback and unchanged native sharing.
3. From apps/web/tripsense run `npm test -- --maxWorkers=4 --minWorkers=1`, `npm run type-check`, `npm run i18n:check` and `npm run build`.
4. On public HTTPS staging inspect the initial HTML as a crawler. Check desktop and mobile browsers, Facebook login/cancel, recipient login return, deleted and restricted posts. Confirm a real publication only with explicit authorization and a test audience. Verify no duplicate Community posts.

## Approval

Approved by user on 2026-12-18 — web-only scope, public Community publication first and sign-in for recipients. The 2026-12-19 amendment makes the Meta app ID optional.

Original implementation completed on 2026-12-18.

## Completion record — 2026-12-18

Implemented the web action on cards, shared-trip detail and the publication notice. Configuration reaches the web image through both CD workflows. See the [web environment example](../../apps/web/tripsense/.env.example) for the build settings.

- Web verification passed with 782 tests across 152 files, including 26 new checks. TypeScript, localization and production build passed. ESLint reported 398 warnings and zero errors. Targeted lint on new files passed.
- Local crawler request returned HTTP 200 with generic Open Graph tags, canonical post URL and no query parameters in the preview. Publication interaction test verified one Community write and removal of the link after deletion.
- Architecture, persistence, security and PR checks found no change to service ownership, data storage, gateway contracts or session checks. Only the configured public origin and post ID enter the shared permalink.
- Release verification remains pending for a registered Meta app, deployed HTTPS build, actual Facebook dialog, recipient sign-in and revocation across accounts. No live post was created.


## Approved amendment — 2026-12-19

The success notice, public trip cards and detail pages share the same URL builder. The amendment supersedes the original App ID requirement.

- Keep the existing Share Dialog when the App ID is valid. For an absent or blank ID, build a native link to `https://www.facebook.com/sharer/sharer.php` with a single `u` parameter containing the same canonical HTTPS post URL, encoded once. Reject malformed nonempty IDs. This fallback depends on Facebook redirect behavior and may change independently of the documented dialog.
- Keep existing eligibility checks and isolated navigation. Never forward the composer URL, source trip ID, session, title or caption. Do not post again or claim success on Facebook. A click opens Facebook for user confirmation.
- Require an explicitly configured public origin for the same Community dataset. Never map localhost posts to production by default. Without a matching origin, explain in the publication notice that a public TripSense link is needed and preserve native sharing. Use matching EN/VI strings. No automatic tunneling, data copying or anonymous access.
- Keep all gateway, service, schema, authorization and event contracts unchanged. Disable both paths by removing the public site URL and rebuilding. Keep the web environment example up to date.
- Verify absent, blank, valid and malformed IDs, private and mock exclusions, missing origin, encoded permalink, click without duplicate publication and safe cancellation. Run the web checks in section 7. On a matching HTTPS deployment, verify recipient access after sign-in and denial after removal.

STATUS: DONE

## Amendment verification — 2026-12-19

- All 788 web tests passed across 152 files, including 32 Facebook-related tests. Type checking, locale checks and production build passed. ESLint reported 398 warnings and zero errors.
- The success banner rendered the correct action for both configured paths and the setup hint for a local-only post. Local crawler smoke check returned HTTP 200 without advertising a production URL.
- No change to persistence, gateway contracts, authentication or service ownership. The link sharer receives only the canonical URL. Existing session and visibility checks remain in force.
- Local Community data has no public HTTPS origin. Live Facebook confirmation and cross-account recipient access remain unverified. No live post was created.

## Approved composer placement — 2026-12-19

The user approved a visible Facebook action beside the existing submit button for PUBLIC trip drafts. Keep the normal Community button independent. Stack the controls on narrow screens. On local-only configurations, clicking explains the HTTPS prerequisite without submitting or navigating. Never open a tunnel automatically.

For a matching public post, reuse its permalink. For a new draft on a configured site, explicitly confirm public Community publication before using the existing preview and submit flow once. Open Facebook only after the server returns an eligible post. Facebook handles sign-in and final consent. Preserve the success link for retries. Never expose draft content, silently publish, or change the visibility of an existing post.

Verify placement, keyboard operation, local guidance, cancellation, duplicate prevention, private/unlisted exclusions, and the existing success, feed and detail flows. No API, storage or authentication changes.

### Composer verification

Chrome with a fixture trip showed the two actions on one row at 900 px and stacked at 375 px without horizontal overflow. The local action opened HTTPS guidance. Integration tests covered visibility changes, cancel without a write, one confirmed publication, navigating to the returned permalink and reusing that link. Newly published drafts continue in the same tab to avoid popup blocking. Existing post links open a separate tab.

The 788 web tests, locale validation, TypeScript and production build passed. ESLint reported zero errors and 398 warnings. The local Community page returned HTTP 200. Live Facebook login and publication remain unverified because this dataset is local-only.
