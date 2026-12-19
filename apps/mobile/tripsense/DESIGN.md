# TripSense Mobile: design direction

Source of truth for how the Flutter app looks. Tokens live in `lib/app/design/app_tokens.dart`,
the Material theme in `lib/app/app_theme.dart`, shared widgets in `lib/core/ui`.

## Design Read

Reading this as: a trip planning app for Vietnamese travelers, in a warm, rounded travel-app
language (white sheets over one orange band, photo-first cards, pill controls), dial
ENERGY 2 / RHYTHM 2 / MOTION 1.

- ENERGY 2: Explore says hello with a full-width orange band; every other screen is white and calm.
- RHYTHM 2: lists stay predictable; Explore breaks them with the band, round service shortcuts and
  one dark planner card.
- MOTION 1: feedback only (160ms chip and tab changes, a haptic tick on taps). No entrance effects.

Identity motif: the orange band with a white sheet curving over it (28px), repeated in small form
by the orange "Ngày N" pill on each itinerary day and the soft orange capsule of the current tab.

## Colour

| Token | Light | Dark | Use | Contrast (light) |
| --- | --- | --- | --- | --- |
| background / card | `#FFFFFF` | `#0A0A0A` / `#171717` | pages, sheets, cards | |
| foreground | `#0A0A0A` | `#FAFAFA` | text | 19.8:1 on white |
| mutedForeground | `#6B6B6B` | `#A1A1A1` | secondary text | 5.3:1 on white |
| muted | `#F5F5F5` | `#262626` | fields, neutral tiles | |
| border | `#E5E5E5` | `#282828` | card and divider hairlines (decorative; content never depends on them) | |
| input | `#8A8A8A` | `#6B6B6B` | 1px edge of text fields and picker fields | 3.45:1 on white, 3.6:1 on the dark page |
| primary | `#171717` | `#E5E5E5` | main buttons, selected chips, the planner card | white text 17.9:1 |
| brand | `#EA580C` | `#FB923C` | orange marks: band top, icons, placeholder icons | 3.2:1 on brandSoft (icons only) |
| brandDeep | `#C2410C` | `#9A3412` | orange surfaces that carry white text: band bottom, "Ngày N" pill | white text 5.2:1 |
| brandText | `#C2410C` | `#FDBA74` | orange words and icons on white or brandSoft | 5.2:1 on white, 4.7:1 on brandSoft |
| brandSoft | `#FFF1E7` | `#2A1A10` | soft orange fills: shortcut circles, current tab capsule, photo stand-ins, empty-state circle | |
| emerald / amber / destructive / blue | | | status only (open today, warnings, delete, links) | emerald 5.5:1 |
| star | `#F59E0B` | | rating stars only | |

### Where orange goes, and why

Orange is the brand and the one accent. It marks where you are and what the app is for:

1. The Explore band (`ExploreBand`): the first thing after launch, so the app reads as TripSense
   and not as a neutral template. A vertical gradient of one hue (`#EA580C` to brandDeep, in both
   themes) gives the white sheet an edge to sit on; it is not decoration.
2. The current tab: a brandSoft capsule behind a brandText icon.
3. Service and tool shortcuts (`ShortcutRow`): brandText icon in a brandSoft circle, so the things
   you can book or do read as actions, not as text.
4. The day number of an itinerary ("Ngày 1"): a brandDeep pill, so long schedules have landmarks.
5. Stand-ins for missing photos (`PlaceholderTile`) and the empty-state circle: warm instead of grey.
6. The planner entry: an orange circle inside the black planner card.
7. Counts and badges (unread, notifications) in brandText.

Orange is never: a large button (main buttons are black), a page background outside the Explore
band, a rainbow or multi-hue gradient, or body text.

### Text on the band

White on brand (`#EA580C`) is only 3.6:1, so the band holds large text only (the app name and the
city, both bold 26px and up). Small labels on the band sit in pills: white pill with black text, or
a 20% black pill with white text (above 5:1 on both ends of the gradient).

## Type

Nunito, the app's own typeface: its rounded strokes match the rounded shapes.
26/32 800 screen title, 32/38 800 city name on the band, 19/26 800 section, 16/22 700 card title,
15/22 500 body, 13/18 500 caption, 12/16 600 micro. Sentence case everywhere; no all-caps labels.

## Shape

| Token | Radius | Use |
| --- | --- | --- |
| `AppRadius.thumb` | 14 | photos inside a row or card, date tiles |
| `AppRadius.control` | 16 | text fields (multi-line safe) |
| `AppRadius.card` | 20 | cards |
| `AppRadius.hero` | 24 | photo cards, covers, maps, the planner card |
| `AppRadius.xxl` | 28 | sheets, dialogs, the white sheet over the band |
| `AppRadius.pill` | full | buttons, chips, search fields, the tab bar |

Buttons are pills (Filled, Outlined, Text, FAB). Round icon buttons are circles.

## Depth

Cards are flat with a 1px border. Shadow (`AppShadows.float`) only for things that float over
content: the tab bar, the map card, sheets.

## Layout

16px gutter, spacing scale 4/8/12/16/24/32. One screen title per tab; Explore's title lives on the
band. One primary action per screen. Explore places are large cards (16:10 image above the facts);
secondary lists are rows with a thumbnail, never text blocks.

A missing place photo shows `PlaceArt` (see Pictures).

Explore, top to bottom: band (menu, app name, search, city, map and other-city pills, city photo), white
sheet with search, service shortcuts, planner card, "Địa điểm ở {city}", category chips, places.
When the map or search suggestions need the room, the band steps aside for a compact header.

## Mobile behaviour

Touch targets are at least 44px (48px for primary actions). The main action of a screen sits
within thumb reach. Sheets for choices, full screens for tasks.

Navigation:

- Bottom: a floating pill of five labelled tabs: Explore, chat, trips, planner, saved. Icons come from
  `InkIcon`: ink outline with an orange fill on the current tab, a muted outline on the others, plus
  the brandSoft capsule. System back on another tab goes to Explore first. On the planner the bar is
  hidden until the four-squares button beside the message box opens it.
- Only Explore, the home page, shows the logo row (menu, logo, bell). Chat, trips and saved have one
  56dp row: menu, page title, the page's own actions, bell. The planner and Explore's map view are
  workspaces: the same row without the bell. Pushed pages keep back and title.
- The menu button opens a side panel that pushes the page aside (`PushDrawer`): the profile, then
  reservations, community, calendar; then settings, support, log out. Each row carries its `InkIcon`;
  log out stays a red line icon.
- The pages behind those rows (reservations, community, calendar, settings, support) and the hotel
  search open with the same `PageBanner`: a brandSoft card with a title, one line and an `EmptyArt`
  drawing. It is not a button.

Scrolling:

- Scrolling down a tab folds the tab bar away; scrolling up or switching tab brings it back.
- Explore: as the band starts to scroll away, a white compact bar fades in with city, search and map;
  the category chips join it once theirs have scrolled out of sight. Orange stays on the band.
- Search on Explore opens a full-page search layer (back, focused box, suggestions) over the page, from
  the box, the band icon or the compact bar. The feed underneath never scrolls or swaps layout, and
  closing returns to the same spot; a submitted search shows its results from the top.
- Place detail: status icons are light over a photo or dark scene and follow the page once the
  header has collapsed.
- Trip detail: each day's header stays pinned while its stops scroll under it.

## Components

Screens use the app's own widgets in `lib/core/ui`, not raw Material ones:

| Need | Widget |
| --- | --- |
| Card | `AppCard` (1px border, no shadow) |
| Filter or choice | `AppChip` |
| Tabs inside a screen | `AppTabBar` with `DefaultTabController` |
| Two-way choice | `AppSegmented` |
| Row | `AppListTile`, `AppCheckTile`, `AppSwitchTile` |
| Shortcuts | `ShortcutRow` (orange circles) |
| Icon on a tile | `IconBadge` (circle from 56px, `accent` for orange) |
| "More" actions | `ActionMenuButton` (bottom sheet; delete and cancel in red) |
| Confirmation | `AppDialog` (last action is the main one) |
| Floating action | `AppFab`; round icons `RoundIconButton` |
| Inline secondary action | `PillButton` (grey pill, icon + short label, e.g. "+ Thêm điểm") |
| Disclosure | `AppExpandable` |
| Screen title | `TabHeader`; the shell adds the menu button |
| Empty screen | `EmptyView`; its drawing (`EmptyArt`) follows the icon it is given |
| Date or time picker inside a form | `OutlinedButton` with `pickerFieldStyle` (looks like a field) |
| Back on pushed screens | `AppBar(leading: linkBack(context))`: goes to Explore when opened from a link |
| Explore top | `ExploreBand`, `ExplorePlanCard` |
| Top of a restaurant or guide page | `DetailHeader` (full name, soft orange tile instead of a photo, key facts) |
| Error with a way out | `ErrorView` with `secondaryLabel` |

Empty screens use one drawing family: ink outline, orange fill, on a soft orange blob, one subject
per kind (saved, chat, notifications, search, trips, ticket, route, signpost). Never a bare icon in
a circle.

## Pictures

Browsing places, trips and plans is visual: large cards with a picture on top. The user chose this over
compact rows; do not shrink them or remove the picture without being asked.

- Real pictures first: the item's photo, or a bundled city photo (`destinationAsset`).
- Without one, places, restaurants and plan suggestions show `PlaceArt` (drawn sky and hills by
  category). It is never presented as a photo.
- Large cards: places on Explore and Saved, restaurants, trips, planner suggestions. A place page opens
  with a tall picture header.
- Card rows with a 72px tile: guides (people) and rental gear.
- A profile shows a cover only when one was uploaded.

## Fields and pickers

- Every text field and picker field has a 1px `input` edge (3:1 against the page) on its muted fill; a
  field is never told apart by a fill alone. Search boxes shaped as pills (Explore) are the exception: the
  magnifier icon and placeholder carry them.
- Labels sit inside the field and float up when it is focused or filled (16px style, drawn at 12px).
  Auth forms use the same labels, not placeholders.
- Errors say which field and what to do ("Nhập tên chuyến đi"), in 12px under the field with the same
  16px inset.
- Date and time pickers use the app theme (`datePickerTheme`, `timePickerTheme`: Nunito, 28px corners, black
  selection) and the app's own "Hủy".

## Page patterns

- Place, trip and restaurant pages open under `PictureHeader`: an edge-to-edge picture that collapses
  into a bar with the name. A guide is a person and keeps `DetailHeader`.
- A pushed page has its own `AppBar` (title beside the back button). Do not wrap it in another
  scaffold, or the status bar loses its colour.
- A long form pins its button with `BottomAction`.
- Chips and in-page tabs share one look: outlined, black when on.
- A whole-page empty state is drawn (`EmptyView`); a small block inside a page is one line of text.
- The profile is the traveler's page: who they are, real counts that lead somewhere, preferences,
  their posts. One way in per thing: no settings button there, no support row in settings.
- The trip's budget sits on the trip page; collections are managed in the Saved tab.

## Keyboard and chat

- An iPhone has no back button: every screen must let the keyboard close by tapping outside or
  dragging (`DismissKeyboard`, `dismissKeyboardOnDrag`, set once in `app.dart`). Chat lists bounce so
  that even a short one can be dragged.
- Menus and sheets opened from a screen with a field close the keyboard first.
- The planner is a chat: a one-row header without logo or bell, history and new chat as its two actions; the trip
  summary card steps aside while typing.
- A plan at a glance names each day's stops; never a grid of category icons.

## Touch and text size

- Hit areas are 44dp or more even when the drawing is smaller (a 36dp pill sits in a 44dp area).
- Rows that can grow with the system font (creator tiles, date tiles, list subtitles) size from their
  content or the text scale; nothing is a fixed height that text can overflow. Check at 1.3.
- Tab headers share one row (56dp content, 16dp gutters) so the title never jumps between tabs.
- Message boxes (chat, comments, planner) share `composerDecoration` and `SendButton`: a pill field
  and a 48dp round paper plane, dimmed until there is text.
- Loading is `AppLoader` (a thin ring in the text colour) through `LoadingView`. The splash is the three
  destination prints flying in and the name appearing under them, with no loader unless the wait is long. It holds still when the
  system turns animations off.
- An icon says what the thing is: weather follows the sky, a social link uses that network's mark,
  a date uses a calendar (not a plane).
- Group map: pins carry the day number; colour only alternates ink and grey, because orange is the flag
  and a rainbow would add accents the app does not have.

## Sign in and sign up

- The mark is the pin and plane from the web app (tool/brand): navy on light surfaces, white on dark ones, and navy on a white tile as the launcher icon. It sits centred in
  the top bar of every auth screen.
- Login and register open on the same frame: the three Da Nang photo prints on top, the VI/EN switch
  in the bar of every auth screen, the title is centred, and the actions are anchored to
  the bottom: provider buttons (one per row, Apple first on iOS), "hoặc", email, then the link to the
  other flow.
- Each later step (password, forgot, reset, verify) has no picture and centres its form vertically, so
  the main button stays above the keyboard.

## Do not

- Add a second accent colour, or use orange for main buttons.
- Put small white text on brand orange.
- Use em dashes, emoji or sparkle icons in UI copy or navigation (the two flags of the language switch
  are the one exception).
- Join facts with middle dots; use a comma or a new line.
- Put a label or pill above a title, or an arrow on a row that is already tappable.
- Invent photos, ratings, counts or reviews; show the real value or nothing.
- Add entrance animations or looping motion.

## Before delivering a UI change

- [ ] New colour pairings checked with the contrast script (4.5:1 text, 3:1 icons and borders).
- [ ] Orange used only in the places listed above.
- [ ] Empty, loading and error states present for every list.
- [ ] Every tap target at least 44px and every control does something.
- [ ] Checked on the emulator in light and dark theme, including the scrolled state.
- [ ] `flutter analyze` and `flutter test` pass.
