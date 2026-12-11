# StarNyx Redesign: Issues

Redesign from fixed stars to user-chosen Hugeicons symbols ("Night Lights" concept).
Hugeicons **Free** package (`stroke-rounded` style only).

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** R001 → R003 → R004 → R005 → (R006, R007) → (R008, R009) → R015. R012 and R013 can run in parallel from the start.


## Epic R-A - Icon Foundation

- [x] **STX-R001**: Add hugeicons and an AppIcon widget to replace AppSvgIcon
  - _Must-have · kind:setup · depends on: —_
  - Adopt Hugeicons (free package, `stroke-rounded` style only) as the app's icon system and introduce one shared `AppIcon` widget.
  - Acceptance criteria:
    - `hugeicons` is added to `pubspec.yaml`; only `package:hugeicons/styles/stroke_rounded.dart` is imported so unused styles are tree-shaken.
    - `AppIcon` exposes `icon`, `color`, `size`, `strokeWidth`; below ~14px it bumps `strokeWidth` so glyphs stay legible.
    - `AppSvgIcon` is removed once R002 lands; `flutter_svg` is dropped if nothing else uses it.
  - Notes:
    - Free package = stroke-rounded only. Filled states must be built with shapes (see R007), not solid icon styles.
- [x] **STX-R002**: Migrate all UI icons to Hugeicons and delete unused SVG assets
  - _Must-have · kind:polish · depends on: STX-R001_
  - Replace the 22 custom SVGs in `assets/icons/` and the 11 `Icons.*` usages (chevrons, check, send, language, circle) with Hugeicons equivalents.
  - Acceptance criteria:
    - No `assets/icons/ic_*.svg` references remain in `lib/`; unused SVG files are deleted.
    - Flag images `vn.png`, `us.png`, `jp.png` are kept.
    - No `Icons.*` / `CupertinoIcons.*` usages remain unless no Hugeicons equivalent exists (documented in the PR).
    - Visual check on welcome, home, switcher sheet, form, journal, settings, backup, about.
- [x] **STX-R003**: Curate the habit symbol catalog (habit_symbols.dart)
  - _Must-have · kind:architecture · depends on: STX-R001_
  - Define the set of ~20 Hugeicons users can pick as a habit's symbol, keyed by stable string ids.
  - Acceptance criteria:
    - Single `const` map from stable key (e.g. `star`, `clover`, `flame`, `heart`, `moon`, `sprout`) to Hugeicons icon, grouped: Nature, Feelings, Energy, Sky, Daily life.
    - `star` is included and is the default/fallback key.
    - Lookup of an unknown key returns the `star` icon (never throws).
    - Every icon is checked at 10px on the dark background; screenshot sheet attached to the PR; illegible icons are excluded.
  - Notes:
    - Keys are a persisted data contract (DB + backups): never rename or reuse a key.

## Epic R-B - Data

- [x] **STX-R004**: Add icon column to starnyxs (schema v3 → v4)
  - _Must-have · kind:architecture · depends on: STX-R003_
  - Persist the chosen symbol per habit.
  - Acceptance criteria:
    - `starnyxs.icon TEXT NOT NULL DEFAULT 'star'`; `schemaVersion` bumped to 4 with a migration from v3.
    - `StarNyx` entity, `copyWith`, `props`, mappers, DAO, create/update use cases carry `icon`.
    - Existing habits read back as `star` after migration.
    - Unknown keys render as `star` (via R003 fallback), no crash.
- [x] **STX-R005**: Support optional icon field in backup export/import
  - _Must-have · kind:backup · depends on: STX-R004_
  - Include `icon` in backups without breaking existing backup files.
  - Acceptance criteria:
    - Export writes `icon` for each StarNyx.
    - Import treats `icon` as optional; missing → `star`; unknown key is kept/falls back without failing validation.
    - `backupFileVersion` is NOT bumped (the codec checks version equality, so a bump would reject every existing backup).
    - Tests: import an old backup without `icon`; round-trip a new backup with `icon`.

## Epic R-C - Form

- [x] **STX-R006**: Symbol picker and 7-day preview in create/edit form
  - _Must-have · kind:feature · depends on: STX-R003, STX-R004_
  - Let users choose the symbol that lights up for each habit.
  - Acceptance criteria:
    - `StarnyxFormBloc` holds `icon` state with a change event; create defaults to `star`, edit loads the saved key.
    - Symbol grid (6 columns, grouped) sits above the color selector; selected item is clearly marked and has a semantics label.
    - Live preview row of 7 days (mix of lit / missed / future) using the selected symbol + color.
    - Saving persists the key; bloc and widget tests cover selection and save.

## Epic R-D - Home

- [x] **STX-R007**: Render habit symbol and new day states in the year grid
  - _Must-have · kind:feature · depends on: STX-R001, STX-R004_
  - Replace fixed star assets in `HomeStarGrid` with the habit's symbol and make day states readable at ~10px.
  - Acceptance criteria:
    - Future / before-start: small dot.
    - Missed: symbol stroke at ~0.15 opacity, no glow.
    - Lit: filled accent-colored disc with soft glow, symbol drawn dark inside (state must read even if the glyph does not).
    - Today: ring outline when not lit; keeps current size emphasis.
    - Existing test keys `home-*-star-cell-*` are preserved.
- [x] **STX-R008**: Replace firework with bloom animation and add haptics
  - _Must-have · kind:polish · depends on: STX-R007_
  - The 12-ray firework is star-shaped; replace it with a symbol-agnostic light-up effect.
  - Acceptance criteria:
    - `_StarFireworkPainter` removed; lighting a day shows a radial bloom + 6–8 soft particles in the accent color, keeping the existing scale pulse.
    - `HapticFeedback.lightImpact()` on light.
    - Un-lighting fades the cell, no celebration.
    - Animation respects reduced-motion (`MediaQuery.disableAnimations`).
- [x] **STX-R009**: Make the check-in action explicit (Light today / Lit)
  - _Must-have · kind:feature · depends on: STX-R007, STX-R012_
  - Today the user must guess that tapping the date bar toggles completion.
  - Acceptance criteria:
    - `SelectedDateBar` shows a clear action with the habit symbol: unlit → "Light today" / "Thắp hôm nay"; lit → "Lit" / "Đã thắp" (still tappable to undo).
    - Disabled state (future, before start, outside 7-day window) is visually distinct and explains why via semantics/tooltip.
    - Separate snackbar messages for light vs unlight (currently both say "Check-in saved").
- [x] **STX-R010**: Show symbol in header plus longest streak and yearly rate
  - _Should-have · kind:feature · depends on: STX-R007_
  - Give each habit a visible identity and surface stats that are already computed but hidden.
  - Acceptance criteria:
    - Habit symbol (~40px, accent color) above the title in `HomeShellView`.
    - `longestStreak` and `completionRateForYear` from `StarNyxProgressStats` are displayed alongside lit days and current streak.
    - Layout holds at 320px width and large text scale.
- [x] **STX-R011**: Show habit symbol in the switcher sheet rows
  - _Should-have · kind:feature · depends on: STX-R001, STX-R004_
  - Habits are currently distinguished only by color in the switcher.
  - Acceptance criteria:
    - Each row in `ConstellationSwitcherSheet` shows the habit's symbol in its color.
    - Active habit highlight still works; reorder still works.

## Epic R-E - Copy & Visuals

- [x] **STX-R012**: Rewrite vi/en/ja copy for the Night Lights voice
  - _Must-have · kind:polish · depends on: —_
  - All copy assumes stars/constellations ("chòm sao" appears 23× in vi.json, 19× in en.json). Rewrite in all three locales.
  - Acceptance criteria:
    - Plain nouns: "constellation / chòm sao" → "habit / thói quen"; metaphor lives in verbs ("light / thắp") and empty states only.
    - Tone: calm, warm, short, adult; no exclamation marks; no guilt on missed days.
    - Error messages are literal (e.g. "Quan sát bị gián đoạn" → "Không tải được nhật ký").
    - New keys: symbol label/helper, light/unlight messages, new-run streak message.
    - `pubspec.yaml` description no longer says "constellation-inspired".
    - vi, en, ja have identical key sets (test or script check).
  - Notes:
    - Examples (vi / en):
    - New habit: "Thói quen mới" / "New habit"
    - Empty: "Đêm còn tối. Chọn một việc nhỏ để thắp mỗi ngày." / "The night is still dark. Pick one small thing to light each day."
    - Lit: "Đã thắp hôm nay." / "Lit for today."
    - Stats: "{} ngày đã thắp · {} ngày liền" / "{} days lit · {} in a row"
    - Symbol helper: "Thứ sẽ sáng lên mỗi ngày bạn làm được." / "What lights up each day you show up."
- [x] **STX-R013**: Localize the reminder notification body
  - _Must-have · kind:notification,bug · depends on: STX-R012_
  - `local_notification_service.dart:129` hardcodes `'Time to check in on your StarNyx.'`, so vi and ja users get English reminders.
  - Acceptance criteria:
    - Body comes from translations in the user's locale, e.g. "{title}: hôm nay bạn đã thắp chưa?" / "{title}: ready to light today?".
    - Scheduled reminders are re-synced after a language change.
    - Test covers body text for at least two locales.
- [x] **STX-R014**: Replace star-specific decorative visuals
  - _Should-have · kind:polish · depends on: STX-R002_
  - Remove remaining fixed-star imagery outside the grid.
  - Acceptance criteria:
    - `welcome_hero_icon.dart`, `app_empty_state.dart`, `about_starnyx_sheet.dart` no longer use star assets; `ic_star.png` removed if unused.
    - `CosmicBackground` / `AnimatedCosmicStarfield` are kept (the night is the canvas in the new concept).

## Epic R-F - Quality

- [x] **STX-R015**: Tests for migration, backups, grid states and symbol picker
  - _Must-have · kind:test · depends on: STX-R004 → STX-R009_
  - Cover the risky parts of the redesign.
  - Acceptance criteria:
    - Drift migration v3 → v4 test: existing rows get `star`.
    - Backup: old file without `icon` imports; new file round-trips.
    - Widget tests for each grid day state (dot / missed / lit / today).
    - Bloc + widget tests for the symbol picker.
    - `flutter test` passes.

## Epic R-G - Post-MVP

- [x] **STX-R016**: Per-symbol light-up animations
  - _Nice-to-have · kind:polish,status:backlog · depends on: STX-R008_
  - Optional flavor per symbol (flame flicker, heart beat, clover spin) on top of the shared bloom.
  - Acceptance criteria:
    - Falls back to the shared bloom for symbols without a custom animation.
    - Respects reduced motion.
- [x] **STX-R017**: Quiet milestones at 7 / 30 / 100 days
  - _Nice-to-have · kind:feature,status:backlog · depends on: STX-R008_
  - Mark streak and total milestones without gamified noise.
  - Acceptance criteria:
    - Derived from existing completion data; no new table.
    - One calm message + slightly stronger glow when a milestone is reached; never shown for losses.
- [x] **STX-R018**: Shareable 'Your year' image
  - _Nice-to-have · kind:feature,status:backlog · depends on: STX-R007_
  - Render the year grid with the habit symbol as an image and share it via `share_plus` (already a dependency).
  - Acceptance criteria:
    - Image contains no journal text; user previews before sharing.
- [x] **STX-R019**: Spec: weekly targets (e.g. 3× per week)
  - _Nice-to-have · kind:architecture,status:backlog · depends on: —_
  - Weekly goals change streak semantics; write a spec before any code.
  - Acceptance criteria:
    - Spec defines streak, completion rate and grid rendering under weekly targets, plus data/backup changes.

---

# StarNyx UI Redesign: Issues (Obsidian Lumina)

Redesign the whole app to the **Obsidian Lumina** design system
(`docs/app_ui_redesign/obsidian_lumina/DESIGN.md`) with a 4-tab bottom navigation
(Habits / Overview / Journal / Settings).

Mockups live in `docs/app_ui_redesign/<screen>/{code.html,screen.png}`. Each issue
names the mockup it implements. Screens that were authored against Luminescent
Precision (`chao_mung`, `chon_thoi_quen_mau`, `thiet_lap_nhac_nho`,
`hoan_tat_onboarding`, `them_thoi_quen`, `tong_quan_thong_ke`,
`sao_luu_xuat_du_lieu`, `chi_tiet_nhat_ky`) must be **ported to Obsidian Lumina**
(Space Grotesk / Plus Jakarta Sans / JetBrains Mono, cyan secondary `#4cd7f6`,
true-black surface tiers), not copied verbatim.

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** U001 → U002 → U003 → U004 → U005 → U006 → U007 → U008 → U009 → U010 → U011 → U012 → U013 → U015 → U016 → U017 → U018 → U019 → U021 → U020 → U022 → U023 → U024. U014 is optional and can be done last.

**Non-goals / mockup fidelity rules (apply to every issue):**
- StarNyx is offline-first with no account and no cloud. Do **not** build: iCloud Sync, Cloud Sync, "OLED Sync", "AI SMART", "Cảm biến tự động", "PRO" badges, "Phiên bản gốc kế thừa", "Xuất báo cáo định kỳ", "Đánh giá ứng dụng", "Tự động sao lưu hàng ngày", "TẦN SUẤT ÁP DỤNG" (weekly targets — see STX-R019 spec, not implemented).
- Replace mockup-only metrics with real data or drop them: "Kỷ luật tự thân PRO" → active habit + real streak; "NHỊP SINH HỌC TỐI ƯU" → drop; "+12%" → drop or compute a real delta; "Cảm xúc hiện tại" / mood / energy / sleep / tags → drop unless U014 is done.
- Replace mockup branding ("Home Habits", "Journal Notes", "Overview List", "New Habit", "Habit Tracker", "LUMINESCENT TRACKER") with localized StarNyx strings.
- "Xóa toàn bộ dữ liệu ứng dụng" (VÙNG NGUY HIỂM) is a real, useful feature for a privacy-first app → keep (U018).
- "Chỉnh sửa ghi chép" (journal detail) requires journal edit support → U015.
- "Chấm sáng #N" = completion count for that habit; "Mục tiêu 22:30" = `reminderTime`; "Đã lưu lúc 22:45" = `createdAt`.

## Epic U-A - Design System Foundation

- [x] **STX-U001**: Bundle Space Grotesk, Plus Jakarta Sans and JetBrains Mono
  - _Must-have · kind:setup · depends on: —_
  - Design: `obsidian_lumina/DESIGN.md` (Typography)
  - The app currently uses the platform default font; Obsidian Lumina needs three families.
  - Acceptance criteria:
    - `google_fonts` is added to `pubspec.yaml` (or the three families are bundled as assets under `assets/fonts/` with `fonts:` declared — pick one and document it in the PR).
    - `AppFonts` (or equivalent) exposes `headline` (Space Grotesk), `body` (Plus Jakarta Sans), `mono` (JetBrains Mono).
    - All numeric/metric styles enable tabular figures (`FontFeature.tabularFigures()`).
    - No runtime network fetch in release builds if `google_fonts` is used (bundle the fonts or use `GoogleFonts.config.allowRuntimeFetching = false`).
    - `flutter test` passes.

- [x] **STX-U002**: Replace AppColors with the Obsidian Lumina palette
  - _Must-have · kind:architecture · depends on: —_
  - Design: `obsidian_lumina/DESIGN.md` (Colors, Elevation & Depth)
  - Acceptance criteria:
    - `AppColors` exposes the Obsidian Lumina tokens: `background #000000`, `surfaceLevel1 #0A0A0C`, `surfaceLevel2 #121215`, `surfaceLevel3 #1A1A1F`, `sheet #16161A`, `borderSubtle rgba(255,255,255,0.08)`, `borderFocus rgba(255,255,255,0.18)`, `textPrimary #F9FAFB`, `textSecondary #9CA3AF`, `textTertiary #4B5563`, `primary #10B981`, `secondary #06B6D4`, `tertiary #F59E0B`, `error #F43F5E` (destructive) / `#FFB4AB` (on-dark error text).
    - Material 3 `ColorScheme` in `AppTheme` is built from these tokens (primary emerald, secondary cyan, tertiary amber, error coral), not `fromSeed`.
    - Legacy cosmic tokens (`backgroundMid`, `backgroundBottom`, `accentViolet`, `accentPink`, `accentLavender`, `accentBlue`, `accentOrange`, `star`, `starMuted`, `sheetTop`, `sheetMid`, `sheetBg`, `pickerBg`, `formCard*`, `previewOuter/Inner`, `lockIcon`, `iconMuted`, `switchTrack`, `sysGreen/Blue/Purple/Orange`, `screenGradient`, `accentGradient`, `accentFillGradient`) are removed or marked `@Deprecated` with a migration note; no new code references them.
    - `starnyxPresetColorHexes` is updated to the mockup palette (violet `#8B5CF6`-ish, blue `#2563EB`-ish, amber `#F59E0B`-ish, emerald `#10B981`-ish) — confirm exact hexes from `them_thoi_quen/code.html` / `chinh_sua_thoi_quen/code.html`.
    - `AppRadius` gains `card = 16`, `sheet = 32` (top), keeps `pill = 9999`; `AppSpacing` gains `pageHorizontal = 16` (mockup uses 1rem margins); `AppLayout.contentMaxWidth = 680`.
    - `AppSize.ctaHeight = 52`, `AppSize.iconButton = 44`, `AppSize.inputMinHeight = 50`.

- [x] **STX-U003**: Rebuild AppTheme typography and component themes
  - _Must-have · kind:architecture · depends on: STX-U001, STX-U002_
  - Design: `obsidian_lumina/DESIGN.md` (Typography, Components)
  - Acceptance criteria:
    - `TextTheme` maps: `headlineLarge/Medium/Small` → Space Grotesk 28/24/20 w700/600/600 with negative tracking; `titleLarge/Medium` → Plus Jakarta Sans 18/16 w600; `bodyLarge/Medium/Small` → Plus Jakarta Sans 16/14/12 w400 h 1.5/1.43/1.5; `labelLarge/Medium/Small` → JetBrains Mono 12/12/10 w500 with 0.04–0.06em tracking.
    - `AppBarTheme`, `CardThemeData`, `DividerThemeData`, `SnackBarThemeData`, `InputDecorationTheme`, `BottomSheetThemeData`, `NavigationBarThemeData` (new, for U006) use the new tokens; no cosmic gradients remain.
    - `AppTheme.dark()` is the only theme; light theme is out of scope.
    - Widgetbook/golden or at least a `flutter test` smoke test renders `AppTheme.dark()` without overflow at 320px and at 2.0 text scale.

- [x] **STX-U004**: Restyle shared widgets to Obsidian Lumina
  - _Must-have · kind:polish · depends on: STX-U002, STX-U003_
  - Design: `obsidian_lumina/DESIGN.md` (Components: Buttons, Habit Cards, Checkboxes, Chips, Journal Entry Card)
  - Acceptance criteria:
    - `GradientOutlineButton` → `AppPrimaryButton` (pill, `#10B981` fill, black w700 label, 52px height, pressed scale 0.98 + `glow-emerald` `0 0 24px rgba(16,185,129,0.15)`); a ghost/secondary variant (`#0A0A0C` fill, hairline border, `#F9FAFB` label) is added.
    - `AppEmptyState`, `AppErrorState`, `AppLoadingIndicator`, `AppSectionTitle`, `AppConfirmDialog`, `AppSheetBackground` use surface tiers + hairlines, no gradients, no starfield.
    - `AppConfirmDialog` destructive action uses `#F43F5E` fill with black label (matches `xac_nhan_xoa_thoi_quen`); neutral action uses white fill with black label.
    - `AppIcon` unchanged (already Hugeicons stroke-rounded).
    - `CosmicBackground` / `AnimatedCosmicStarfield` are deleted; screens use a plain `#000000` scaffold (or a very subtle radial emerald glow only on the home header, per `trang_chu`).
    - `AppSheetBackground` is deleted once no caller remains (sheets are replaced by full-screen routes in U006+).

- [x] **STX-U005**: Remove cosmic/starfield remnants and dead assets
  - _Should-have · kind:polish · depends on: STX-U004_
  - Acceptance criteria:
    - No references to `CosmicBackground`, `AnimatedCosmicStarfield`, `AppColors.screenGradient`, `accentGradient`, `accentFillGradient`, `sheetTop/Mid`, `backgroundMid/Bottom` remain in `lib/`.
    - `assets/icons/ic_star.png` removed if unused; `assets/logo.png`, `splash.png`, `splash_background.png` are regenerated or replaced with the Obsidian Lumina mark (or removed if the splash is reconfigured) — document in the PR.
    - `flutter_native_splash.yaml` and `flutter_launcher_icons.yaml` updated to the new background (`#000000`) and icon if assets change.
    - `flutter analyze` clean.

## Epic U-B - Navigation Shell

- [x] **STX-U006**: Introduce 4-tab bottom navigation (Habits / Overview / Journal / Settings)
  - _Must-have · kind:architecture · depends on: STX-U003, STX-U004_
  - Design: `trang_chu/code.html`, `tong_quan_thong_ke/code.html`, `nhat_ky/code.html`, `cai_dat/code.html` (bottom `<nav>`)
  - Acceptance criteria:
    - New `AppShell` (or `MainShell`) widget hosts an `IndexedStack` of 4 tabs with a `NavigationBar` styled per mockup: `#000000`/85% + `backdrop-blur`, hairline top border, 20px Hugeicons stroke-rounded icons, `label-sm` JetBrains Mono labels, active tab tinted emerald with a small indicator dot.
    - Tabs: Habits (`strokeRoundedCheckmarkCircle02` or equivalent), Overview (`strokeRoundedChartBarLine` / `strokeRoundedAnalytics01`), Journal (`strokeRoundedNote01` / `strokeRoundedEdit02`), Settings (`strokeRoundedSettings01`). Exact Hugeicons names to be confirmed against `hugeicons` 4.4.0.
    - `AppRoutes` gains `/habits`, `/overview`, `/journal`, `/settings`; `AppRouter.onGenerateRoute` builds the shell; deep links / initial route default to `/habits`.
    - `HomePage` no longer owns the settings/journal/create entry points via bottom sheets; those move to their tabs / full-screen routes.
    - `HomeSwipeUpHint` and the swipe-up gesture are removed; `ConstellationSwitcherSheet` is removed (replaced by U009 habit list screen).
    - State (scroll position, selected tab) is preserved across tab switches (`IndexedStack`).
    - Widget test: tapping each tab shows the right screen; back button on a non-Habits tab returns to Habits (or exits, per platform convention — document choice).

## Epic U-C - Habits Tab (Home)

- [x] **STX-U007**: Restyle the Habits (home) screen to `trang_chu`
  - _Must-have · kind:feature · depends on: STX-U004, STX-U006_
  - Design: `docs/app_ui_redesign/trang_chu/{code.html,screen.png}`
  - Acceptance criteria:
    - Top app bar: emerald dot + localized StarNyx wordmark (Space Grotesk w700) on the left; search icon and circular avatar/profile button on the right. Search opens a habit filter/jump sheet (or is removed if not scoped — document choice; do not ship a dead button).
    - Header: habit symbol in a large amber-tinted circle with soft glow (per mockup), habit title in Space Grotesk w700 28px, description in amber `#F59E0B` (or accent) below.
    - Year grid: 18×N dot matrix on a `#0A0A0C` rounded-2xl card with hairline border; lit cells are amber/accent filled discs with glow; missed cells are dim dots; today has a ring; future cells are faint dots. Cell size and gap match mockup (~12px cells, 3px gap).
    - Below grid: year stepper row (`‹ 2026 ›` + "Hôm nay" pill + "N ngày còn lại" in amber mono).
    - Selected-date bar: large pill with chevrons, date in Space Grotesk, and the light/unlight action with the habit symbol (reuse `SelectedDateBar` logic, restyle).
    - Stats row: `{} ngày đã thắp · {} ngày liền · {} tốt nhất · {}% tỉ lệ` in JetBrains Mono, amber for the rate.
    - Bottom nav is provided by U006; the mockup's in-screen nav is not duplicated.
    - Layout holds at 320px width and 2.0 text scale; grid remains square cells.
    - Existing test keys `home-*-star-cell-*` are preserved.
    - `HomeLoadingView` and `HomeErrorView` are restyled to match (skeleton on `#0A0A0C`, no starfield).

- [x] **STX-U008**: Habit list / switcher screen (`quan_ly_thoi_quen`)
  - _Must-have · kind:feature · depends on: STX-U006, STX-U007_
  - Design: `docs/app_ui_redesign/quan_ly_thoi_quen/{code.html,screen.png}`
  - Replaces `ConstellationSwitcherSheet` with a full-screen route (pushed from the Habits tab app bar or a "switch habit" affordance).
  - Acceptance criteria:
    - Header: back chevron, title "Bảng thói quen" (localized), subtitle "Chuyển, viết hoặc điều chỉnh".
    - "Đang tập trung" pill (cyan outline, cyan dot + label) showing the active habit.
    - Three action tiles: Settings (→ Settings tab), Journal (→ Journal tab), Add (→ create form).
    - "Các thói quen của bạn" section with a "Sửa" toggle that enables reorder mode (drag handles), reusing `SaveStarNyxOrderUseCase`.
    - Each habit row: tinted rounded card (accent at ~12% opacity), leading squircle with the habit symbol in the accent color, title in accent, subtitle `HH:mm · <description or reminder>`, trailing edit pencil.
    - Tapping a row selects it as active and pops back to Habits; tapping the pencil opens the edit form.
    - Footer: `CHUỖI {}/{} HOÀN THÀNH` (mono, emerald dot) — real data: habits with a completion today / total habits. Drop "Đồng bộ đám mây".
    - Empty state when there are no habits (reuse `AppEmptyState`).
    - Widget tests: select, reorder, edit, empty state.

## Epic U-D - Overview Tab

- [x] **STX-U009**: Aggregate stats use case for Overview
  - _Must-have · kind:architecture · depends on: —_
  - Design: `tong_quan_thong_ke/code.html` (data requirements)
  - Acceptance criteria:
    - New `LoadOverviewStatsUseCase` returns, for a given year (and optionally a week/month range): total lit days across all habits, best current streak across habits, per-habit `{ id, title, icon, color, currentStreak, longestStreak, completedCountForYear, validDayCountForYear, completionRateForYear }`, and an overall completion rate (sum of completed / sum of valid days).
    - Reuses `StreakUtils` and `LoadStarNyxProgressStatsUseCase` logic; no duplicated streak math.
    - New `OverviewBloc` (or extend `HomeBloc` — prefer a dedicated bloc) exposes `OverviewState` with `status`, `year`, `range` (week/month/year), `stats`.
    - Unit tests cover: empty DB, one habit, multiple habits with different start dates, year boundary.
    - No schema change.

- [x] **STX-U010**: Overview screen (`tong_quan_thong_ke`)
  - _Must-have · kind:feature · depends on: STX-U006, STX-U009_
  - Design: `docs/app_ui_redesign/tong_quan_thong_ke/{code.html,screen.png}`
  - Acceptance criteria:
    - Header: small mono overline "TỔNG QUAN" (localized, not "LUMINESCENT TRACKER") + title "Tổng quan" (Space Grotesk w700) + avatar button.
    - Range selector: three pills — "Tuần này" / "Tháng này" / "Năm {year}" — active pill is emerald-tinted with emerald border and text.
    - Hero card: "TỶ LỆ HOÀN THÀNH" mono label, big percentage (Space Grotesk w700 40px, tabular), a circular progress ring in emerald with glow, and a sub-line "Đã thắp {n} / {total} ngày" (drop the fake "+12%" and "Vượt mục tiêu 80%" unless a real target is added — document choice).
    - Two stat tiles: "ĐÃ THẮP SÁNG" (flame icon, `{n} / 365`, `{pct}% chặng đường`) and "CHUỖI DÀI NHẤT" (trophy icon, `{n} ngày`, "Kỷ lục cá nhân").
    - "Ma Trận Kỷ Luật" heatmap card: 7×N grid of rounded squares colored by completion density for the selected range (emerald scale; amber for the current week if desired). Legend "Ít → Nhiều".
    - "Theo Từng Thói Quen" list: per-habit row with symbol in accent-tinted circle, title, "Chuỗi {n} ngày liền", trailing percentage (accent) and a thin progress bar. "Chi tiết" link is optional — if present it navigates to the habit's edit screen or is removed.
    - Drop "NHỊP SINH HỌC TỐI ƯU" / "Thời Gian Tập Trung Cao Nhất" entirely (not derivable).
    - Empty state when no habits exist.
    - Layout holds at 320px and 2.0 text scale; heatmap scrolls horizontally if needed.
    - Widget tests: renders with mocked bloc for empty / one habit / many habits; range switching dispatches the right event.

## Epic U-E - Journal Tab

- [x] **STX-U011**: Journal list screen (`nhat_ky`)
  - _Must-have · kind:feature · depends on: STX-U006_
  - Design: `docs/app_ui_redesign/nhat_ky/{code.html,screen.png}`
  - Replaces `JournalBottomSheet` with a full-screen tab.
  - Acceptance criteria:
    - Header: close/back affordance is removed (it's a tab); title "Nhật ký" (Space Grotesk w700) with a small emerald dot + "Đang đồng bộ" replaced by a real subtitle (e.g. entry count or the active habit name) or dropped.
    - Search icon filters entries by content (local, in-memory); calendar icon jumps to a date (or is removed — document choice; do not ship a dead button).
    - Drop "Cảm xúc hiện tại" mood chips unless U014 is done.
    - Entry list: each card shows a colored dot (habit accent), entry title (first line or "Nhật ký ngày {n}"), timestamp in mono (`dd/MM/yyyy HH:mm`), body text (Plus Jakarta Sans, 1.6 line-height, max 4 lines with "Xem thêm"), and tag chips only if U014 is done.
    - Tapping a card opens the journal detail screen (U012).
    - Bottom input bar: mic icon is removed (no voice feature); text field "Viết vài dòng về hôm nay..." + amber circular send button (disabled state when empty).
    - Entries are shown for the **active habit** by default, with a habit switcher affordance (or an "All habits" filter) — document choice; the mockup implies a single stream.
    - Empty state, loading state, error state all restyled.
    - Widget tests: list renders, search filters, send dispatches save, empty state.

- [x] **STX-U012**: Journal detail screen (`chi_tiet_nhat_ky`)
  - _Must-have · kind:feature · depends on: STX-U011_
  - Design: `docs/app_ui_redesign/chi_tiet_nhat_ky/{code.html,screen.png}`
  - Acceptance criteria:
    - Header: back chevron, title "Chi tiết nhật ký" (localized), overflow menu (delete entry) and avatar.
    - Meta row: habit chip (symbol + "{habit} · Mục tiêu {reminderTime}") and "Chấm sáng #{n}" chip (n = completion count for that habit up to and including the entry date) in emerald.
    - Date line: calendar icon + "Thứ Hai, 19/11/2026 · Đã lưu lúc 22:45" (mono).
    - "TRẠNG THÁI PHẢN CHIẾU" card: drop mood/energy/sleep unless U014 is done; if U014 is not done, omit the whole card.
    - "GHI NHẬN SÂU" section: entry title (first line, Space Grotesk w600) + full body text.
    - "ĐIỂM CỐT LÕI" pull-quote block: only if the entry has a detectable quote — otherwise omit. Do not fabricate.
    - "Chỉ số ngày ghi nhận" grid: drop "Lên giường / Tắt màn hình / Nhịp tim / Duy trì liên tục" unless U014 is done; "Duy trì liên tục {n} ngày" (current streak) is derivable and may be kept.
    - "TỪ KHÓA LIÊN KẾT" chips: only if U014 is done.
    - Primary CTA: "Chỉnh sửa ghi chép" (emerald pill) → opens the journal editor prefilled with the entry (requires U015).
    - Secondary CTA: "Chia sẻ thói quen" → reuses the share-year-image flow from STX-R018 if available, otherwise removed.
    - Destructive link: "Xóa nhật ký này" → confirm dialog → delete + pop.
    - Widget tests: renders with a mocked entry; delete flow; edit navigation.

- [x] **STX-U013**: Journal edit support
  - _Must-have · kind:feature · depends on: STX-U011_
  - Acceptance criteria:
    - `JournalBloc` gains `JournalEntryUpdated` event and `updateJournalEntry` path in `SaveJournalEntryUseCase` (or a new `UpdateJournalEntryUseCase`) that preserves `id` and `createdAt`, updates `content` and `date`.
    - `JournalEntryRepository` gains `updateJournalEntry(JournalEntry)`; Drift implementation updates by `id`.
    - Editor screen (reuse the input area from U011 as a full-screen editor) supports create and edit modes.
    - Backup export/import round-trips edited entries unchanged (no schema change; `id` is already exported).
    - Unit + bloc tests for update; widget test for edit flow.

- [x] **STX-U014**: (Optional) Journal metadata — mood, energy, sleep, tags
  - _Nice-to-have · kind:architecture,status:backlog · depends on: STX-U011_
  - Only do this if the team wants the mockup's "Cảm xúc hiện tại" / "TRẠNG THÁI PHẢN CHIẾU" / "TỪ KHÓA LIÊN KẾT" to be real.
  - Acceptance criteria:
    - Schema v4 → v5: `journal_entries` gains `mood TEXT NULL`, `energy INTEGER NULL` (1–5), `sleep_minutes INTEGER NULL`, `tags TEXT NULL` (JSON array). Migration tested.
    - `JournalEntry` entity, mappers, DAO, backup codec (optional fields, no version bump) carry the new columns.
    - Journal editor exposes mood picker (4 options: Bình an / Đầy năng lượng / Tập trung / Mỏi mệt), energy dots (1–5), sleep duration picker, tag input.
    - Journal detail renders the metadata card and tag chips.
    - All new fields are optional; old backups import cleanly.
    - If this issue is rejected, U011/U012 must ship without those sections.

## Epic U-F - Settings Tab

- [x] **STX-U015**: Settings screen (`cai_dat`)
  - _Must-have · kind:feature · depends on: STX-U006_
  - Design: `docs/app_ui_redesign/cai_dat/{code.html,screen.png}`
  - Replaces `SettingsBottomSheet` with a full-screen tab.
  - Acceptance criteria:
    - Header: back chevron is removed (tab); title "Cài đặt" (Space Grotesk w700) + subtitle "Tùy biến & Hệ thống" (mono, muted). Drop "OLED Sync" pill.
    - Profile card: squircle with a person icon (or the app logo), title "Kỷ luật tự thân" → replace with the active habit's title or "StarNyx" + real subtitle "Chuỗi thói quen: {n} ngày liên tục" (real streak). Drop "PRO" badge and the green check.
    - Section "TÙY CHỌN CHUNG" (mono overline, right-aligned count "3 mục" → real count or drop):
      - Ngôn ngữ — value = current locale name, chevron → language picker (reuse existing `_showLanguagePicker`, restyled).
      - Thông báo & Nhắc nhở — subtitle = real next reminder time across habits (or "Chưa có nhắc nhở"), trailing switch that toggles all reminders on/off (or navigates to a reminders screen — document choice; do not ship a dead switch).
      - Giao diện — value "Sâu & Tối ưu pin màn hình OLED" → replace with "Obsidian Lumina" (static) or drop the row; do not fake a theme picker.
    - Section "DỮ LIỆU & LƯU TRỮ" (overline + right-aligned "iCloud: Sẵn sàng" → drop or replace with "Trên thiết bị"):
      - Sao lưu & Nhập dữ liệu — subtitle = real last-export time if tracked, else "Xuất hoặc nhập tệp sao lưu"; chevron → backup screen (U016).
      - Đồng bộ Cloud Sync — **drop entirely** (no cloud).
      - Xuất báo cáo định kỳ — **drop entirely** (not implemented).
    - Section "GIỚI THIỆU & HỖ TRỢ":
      - Giới thiệu ứng dụng — chevron → about screen (restyle `AboutStarnyxSheet` as a full-screen route or keep as a sheet; document choice).
      - Đánh giá ứng dụng & Phản hồi — **drop** unless a store link is wired; if kept, it must open the real store listing.
      - Quyền riêng tư & Bảo mật — chevron → a short privacy statement screen (reuse `about_privacy_*` copy) or drop.
      - Phiên bản — value = real `PackageInfo` version + build number.
    - Footer: app logo mark + "StarNyx" (Space Grotesk w700) + tagline "Từng bước nhỏ mỗi ngày — Vun đắp sự bền bỉ" + "Made with discipline for iOS & Android" (mono, muted). Drop "OLED devices".
    - All rows are 44px+ touch targets; section cards use `#0A0A0C` + hairline + 16px radius.
    - Widget tests: renders, language picker opens, version is shown.

- [x] **STX-U016**: Backup & export screen (`sao_luu_xuat_du_lieu`)
  - _Must-have · kind:feature · depends on: STX-U015_
  - Design: `docs/app_ui_redesign/sao_luu_xuat_du_lieu/{code.html,screen.png}`
  - Replaces `BackupSettingsSheet` with a full-screen route pushed from Settings.
  - Acceptance criteria:
    - Header: back chevron + title "Sao Lưu & Xuất Dữ Liệu" (localized) + avatar.
    - Section "ĐỒNG BỘ ĐÁM MÂY" → **drop entirely** (iCloud Sync, auto-backup toggle). Replace with a single "Sao lưu thủ công" explainer card if desired.
    - Section "TỆP TIN & XUẤT NHẬP":
      - "Xuất bản sao lưu (JSON)" — description, then a full-width black pill button "Xuất tệp JSON an toàn" with download icon → triggers the existing export flow (passphrase dialog → privacy warning → share sheet).
      - "Nhập dữ liệu từ bản sao lưu" — description, then a full-width black pill button "Chọn tệp sao lưu" with folder icon → triggers the existing import flow (file picker → passphrase if encrypted → confirm → import).
    - Section "PHÂN TÍCH DUNG LƯỢNG":
      - "Lưu trữ cục bộ (Offline)" with a real on-disk size of `starnyx.sqlite` (via `path_provider` + `File.length()`), "Bảo mật thiết bị 100%" → replace with "Dữ liệu không rời khỏi thiết bị".
      - A segmented bar showing relative sizes of habits / journal entries / completions (computed from row counts × approximate row size, or just row counts — document method).
      - Three tiles: "Thói quen {n} Đang theo dõi", "Nhật ký {n} Lượt thắp sáng" → rename to "{n} ghi chú", "Ghi chú {n} Dòng suy ngẫm" → drop or merge with the journal tile.
    - Section "VÙNG NGUY HIỂM":
      - "Xóa toàn bộ dữ liệu ứng dụng" — coral title, description, full-width red (`#DC2626` / `#F43F5E`) pill button "Xóa tất cả dữ liệu" with trash icon → requires typing a confirmation phrase or a two-step confirm dialog → calls the new `DeleteAllDataUseCase` (U017) → signs out to onboarding / empty state.
    - Export/import success and error snackbars preserved.
    - Widget tests: export button triggers bloc event; delete-all requires confirmation; size is displayed.
    - Choices: no avatar or "Sao lưu thủ công" card (nothing real to show); segmented bar uses row counts; tiles = habits / check-ins / journal notes; delete-all is a two-step confirm, then the shell reloads and lands on the empty Habits tab (import does the same).

- [x] **STX-U017**: Delete-all-data use case
  - _Must-have · kind:architecture · depends on: —_
  - Acceptance criteria:
    - New `DeleteAllDataUseCase` wipes `completions`, `journal_entries`, `starnyxs`, and resets `app_settings` to a single empty row, inside one Drift transaction.
    - Repositories gain `deleteAll*()` methods (or a single `AppDatabase.clearAll()` used by the use case via a new `DataResetRepository`).
    - Notifications are cancelled (`SyncNotificationsUseCase` gains `cancelAll()` or is called per deleted habit).
    - `ActiveStarnyxColorCache` is cleared.
    - After deletion, the app returns to the onboarding/first-run state (U020) or an empty Habits tab — document choice.
      - Choice: empty Habits tab until U024 adds the onboarding flag (reset it in `DeleteAllDataUseCase`).
    - Unit test: seed DB → delete all → all tables empty, settings reset.
    - Backup export before delete is **not** automatic; the UI must warn that this is irreversible.

## Epic U-G - Form (Create / Edit Habit)

- [x] **STX-U018**: Restyle create/edit habit form (`them_thoi_quen` / `chinh_sua_thoi_quen`)
  - _Must-have · kind:feature · depends on: STX-U004_
  - Design: `docs/app_ui_redesign/them_thoi_quen/{code.html,screen.png}`, `docs/app_ui_redesign/chinh_sua_thoi_quen/{code.html,screen.png}`
  - The form becomes a full-screen route (pushed), not a bottom sheet.
  - Acceptance criteria:
    - Header: back chevron (create) / close X (edit) on the left, centered title "Thói quen mới" / "Sửa thói quen" (Space Grotesk w600), avatar on the right.
    - "Tiêu đề" label + counter `{n}/60` (mono, muted) + pill text field with hint "Bạn muốn duy trì điều gì?".
    - "Mô tả" label + counter `{n}/160` + multi-line pill field.
    - "Biểu tượng" section: title + helper "Thứ sẽ sáng lên mỗi ngày bạn làm được." + category filter chips (TẤT CẢ / NATURE / FEELINGS / ENERGY / SKY / DAILY LIFE) + 6-column symbol grid. Selected symbol is filled with the accent color and a dark glyph; unselected are `#121215` circles with muted glyphs.
    - "Xem trước chuỗi ngày" / "XEM TRƯỚC CHUỖI NGÀY" preview row: 7 cells showing future/missed/lit/today states with the selected symbol + color (reuse `_SevenDayPreview`, restyle).
    - "Màu sắc" section: label + "HỔ PHÁCH" (or the selected color name) chip on the right + row of color dots (violet, blue, amber, emerald) + a custom-color picker dot. Selected dot has a ring.
    - "Nhắc nhở hằng ngày" card: bell icon in emerald-tinted squircle, title, subtitle "Bật để nhận thông báo thúc đẩy", trailing switch (emerald when on). Below: "Giờ nhắc nhở" row with the time in emerald mono + a clock icon → time picker.
    - "Ngày bắt đầu" row: calendar icon, label "Ngày bắt đầu", value "Hôm nay, 19/11/2026" (or the picked date), chevron → date picker.
    - Edit mode only: "Tích tiểu thành đại" / milestone hint card is optional — drop or replace with a real streak hint.
    - Edit mode only: "Xóa thói quen" destructive text button (coral) above the CTA → opens U019 dialog.
    - Primary CTA: full-width pill, gradient violet→emerald (create) or solid emerald (edit), black w700 label "Lưu thói quen" / "Cập nhật thói quen" with a check icon.
    - Validation errors use coral text; disabled CTA when title is empty.
    - Layout holds at 320px and 2.0 text scale; the symbol grid scrolls if needed.
    - Widget tests: create flow, edit flow, symbol selection, color selection, validation.

- [x] **STX-U019**: Delete-habit confirmation dialog (`xac_nhan_xoa_thoi_quen`)
  - _Must-have · kind:feature · depends on: STX-U004, STX-U018_
  - Design: `docs/app_ui_redesign/xac_nhan_xoa_thoi_quen/{code.html,screen.png}`
  - Acceptance criteria:
    - `AppConfirmDialog` (or a new `AppDestructiveDialog`) matches the mockup: centered card on `#16161A` with hairline border and 32px radius, trash icon in a coral-tinted circle with glow, title "Xóa thói quen này?" (Space Grotesk w700), a chip showing the habit symbol + title + "Bắt đầu {date}", body copy "Thao tác này sẽ xóa vĩnh viễn thói quen và toàn bộ dữ liệu tiến trình liên quan trên máy.", two pill buttons: "Hủy" (ghost, `#1F1E24` fill) and "Xóa" (coral `#F43F5E` fill, black label, glow).
    - Used by the edit form's delete action and by any other delete-habit entry point.
    - Barrier is `#000000` at ~78% with a subtle blur; dialog animates scale 0.94→1 + fade.
    - Respects reduced motion.
    - Widget test: confirm and cancel paths.

## Epic U-H - Onboarding

- [x] **STX-U020**: Onboarding flow — welcome screen (`chao_mung`)
  - _Must-have · kind:feature · depends on: STX-U004, STX-U006_
  - Design: `docs/app_ui_redesign/chao_mung/{code.html,screen.png}`
  - Acceptance criteria:
    - Shown on first launch (no habits and `onboarding_completed` flag not set) instead of the empty Habits tab.
    - Top: page indicator (3 dots, first is emerald and elongated) + "Bỏ qua →" text button on the right (skips to the last step or to the app with no habits — document choice).
    - Hero: concentric circles with a sprout/leaf glyph in emerald, floating dots (amber, violet, emerald), a "365 ngày" pill with flame icon, and a "Tối giản · Cải tiến từ phiên bản gốc" pill → replace the latter with "Tối giản · Riêng tư · Ngoại tuyến" or drop.
    - Overline "KỶ NGUYÊN TỰ KỶ LUẬT" (emerald, mono) → replace with a StarNyx-appropriate overline, e.g. "KỶ LUẬT MỖI NGÀY".
    - Headline "Chào mừng trở lại." → "Chào mừng." or "Bắt đầu hành trình." (localized); the word "trở lại" is wrong for first-run.
    - Subhead: "Từng bước nhỏ mỗi ngày — Vun đắp sự bền bỉ và làm chủ cuộc sống của chính bạn."
    - Three feature rows (icon in tinted squircle + title + subtitle + trailing accent):
      - "Ma trận điểm 365 ngày" / "Thắp sáng từng ô vuông theo tiến trình kiên định" (grid icon, emerald).
      - "Bảo mật ngoại tuyến" / "Dữ liệu thói quen lưu cục bộ hoàn toàn trên máy" (shield icon, violet) + trailing "100% Riêng tư" pill.
      - "Nhắc nhở tinh tế" / "Thông báo nhẹ nhàng đúng nhịp sinh học" (bell icon, amber).
    - Interactive demo card: "Uống 500ml nước ấm" with a check circle — tapping it toggles a lit state with haptic + bloom (reuse the grid cell animation). This is a self-contained demo, not persisted.
    - Primary CTA: full-width emerald pill "Tạo thói quen đầu tiên →" → goes to U021 (template picker) or directly to the create form — document choice; mockup implies template picker.
    - Secondary link: "Tôi đã có tài khoản / Khôi phục dữ liệu" → opens the backup import flow (U016).
    - Footer: shield icon + "Không yêu cầu đăng ký phức tạp · Mặc định bảo mật" (mono, muted).
    - Widget test: renders, CTA navigates, skip works.

- [x] **STX-U021**: Onboarding flow — template picker (`chon_thoi_quen_mau`)
  - _Must-have · kind:feature · depends on: STX-U020_
  - Design: `docs/app_ui_redesign/chon_thoi_quen_mau/{code.html,screen.png}`
  - Acceptance criteria:
    - Header: back chevron, "BƯỚC 2/3" (mono), "Bỏ qua" on the right, avatar.
    - Overline "BƯỚC 2 TRÊN 3 · Khởi tạo nền tảng" (emerald dot + mono).
    - Headline "Bắt đầu với sự tinh gọn" (Space Grotesk w700) + subhead "Chọn từ 1 đến 3 thói quen mẫu để kiến tạo chu kỳ tích cực. Mọi mục tiêu đều có thể tinh chỉnh sau này."
    - Category filter chips: Tất cả / Sức khỏe / Tâm trí / Kỷ luật / Năng lượng (horizontal scroll).
    - Template list: each row is a card with a tinted squircle icon, title, subtitle, a tag chip (e.g. "Dễ thực hiện", "Cốt lõi", "Tâm trí", "Thể chất", "Cảm xúc") + duration/frequency in mono, and a trailing check circle (emerald filled when selected, empty otherwise).
    - Templates (at least): Uống 500ml nước ấm (06:30, water, emerald), Ngủ sâu trước 23:00 (22:15, moon, amber), Đọc sách 15 phút (book, violet), Vận động nhẹ 10 phút (run, emerald), Viết 3 điều biết ơn (pencil, amber). Each template maps to a `HabitSymbols` key, a color, a reminder time, and a description.
    - "Tự tạo thói quen theo ý bạn" row with a plus icon → opens the create form (U018) and skips the rest of onboarding.
    - Footer: "ĐÃ CHỌN: {n} / 3 THÓI QUEN" (mono, emerald dot) + "Khuyên dùng 1-3" (muted) + full-width emerald pill "Tiếp tục thiết lập ({n}) →" (disabled when 0 selected) + helper "Bạn hoàn toàn tự do xóa bỏ hoặc bổ sung thói quen trong tương lai."
    - Selecting more than 3 shows a snackbar and does not select.
    - Widget tests: select/deselect, max 3, continue disabled at 0.

- [x] **STX-U022**: Onboarding flow — reminder setup (`thiet_lap_nhac_nho`)
  - _Must-have · kind:feature · depends on: STX-U021_
  - Design: `docs/app_ui_redesign/thiet_lap_nhac_nho/{code.html,screen.png}`
  - Acceptance criteria:
    - Header: back chevron, "BƯỚC 2/3" → fix to "BƯỚC 3/3" (mono), "Bỏ qua", avatar.
    - Overline "BƯỚC 3 TRÊN 3 · KÍCH HOẠT KỶ LUẬT" (emerald dot + mono).
    - Headline "Nhắc nhở đúng nhịp sinh học" with "nhịp sinh học" in emerald + subhead "Khoảng lặng nhắc nhở nhẹ nhàng vào mỗi ngày giúp bạn không bao giờ bỏ lỡ cam kết với bản thân."
    - "{n} THÓI QUEN ĐÃ CHỌN" overline + "Đã đồng bộ" pill (emerald) → replace with "Đã lưu" or drop.
    - One row per selected template: icon in tinted squircle, title, "Giờ nhắc mặc định: {time} {Sáng|Tối}" with a clock icon, trailing edit pencil → opens a time picker for that template.
    - "Khung giờ nhắc chung" card: title + subtitle "Tổng kết & chuẩn bị nhịp sống hôm sau", a large time display (Space Grotesk w700, emerald, tabular) with up/down chevrons, and "TẦN SUẤT ÁP DỤNG" chips: "Mỗi ngày" (active, emerald) / "T2 – T6" / "Tùy chỉnh". **Drop "Tùy chỉnh"** unless weekday selection is implemented; "T2 – T6" may be kept if it maps to a real per-habit weekday reminder — otherwise drop both and keep only "Mỗi ngày". Document choice.
    - "Âm thanh & Rung Haptic" row: phone-vibrate icon in emerald squircle, title, subtitle "Phản hồi xúc giác tinh tế, êm ái khi đến giờ", trailing switch (emerald). Wires to a real `hapticsEnabled` setting (or is dropped if not wired — do not ship a dead switch).
    - "Thông báo thông minh" row: **drop entirely** ("AI SMART" is not a feature).
    - Primary CTA: full-width emerald pill "Bắt đầu hành trình kỷ luật →" → creates the selected habits (via `CreateStarNyxUseCase` for each template), schedules reminders, sets `onboarding_completed = true`, and navigates to the Habits tab.
    - Footer: sliders icon + "Bạn luôn có thể tùy chỉnh hoặc tắt thông báo bất cứ lúc nào trong Cài đặt." (mono, muted).
    - If habit creation fails midway, roll back created habits and show an error.
    - Widget tests: time edit, continue creates habits, skip path.

- [x] **STX-U023**: Onboarding flow — completion screen (`hoan_tat_onboarding`)
  - _Must-have · kind:feature · depends on: STX-U022_
  - Design: `docs/app_ui_redesign/hoan_tat_onboarding/{code.html,screen.png}`
  - Acceptance criteria:
    - Overline pill at top: emerald dot + "HOÀN TẤT KHỞI ĐỘNG · BƯỚC VÀO KỶ NGUYÊN MỚI" (mono) → replace with "HOÀN TẤT · SẴN SÀNG BẮT ĐẦU".
    - Back chevron (top-right in mockup — move to top-left for consistency) → returns to U022.
    - Hero: concentric circles with a leaf/sprout glyph in emerald with a gradient ring (emerald→amber) and glow; small floating icons (chevron, badge) — keep subtle.
    - Headline "Sẵn sàng bứt phá!" → drop the exclamation (tone rule) → "Sẵn sàng." or "Bạn đã sẵn sàng." with "bứt phá" in emerald underline if desired.
    - Subhead: "Ngọn lửa thói quen đầu tiên đã được thắp sáng. Hãy kiên trì từng ngày để hoàn thiện bức tranh 365 ngày rực rỡ của chính bạn."
    - "CAM KẾT KHỞI ĐIỂM CỦA BẠN" card: shield-check icon + overline + "Đã sẵn sàng" pill (emerald). One row per created habit: icon in tinted square, title, "{time} Mỗi sáng/tối · {subtitle}", trailing emerald check circle.
    - "Chấm sáng mục tiêu năm" row: label + "1 / 365 Ngày" (emerald, tabular) + a thin progress bar (emerald fill on `#121215` track).
    - Quote block: "Kỷ luật không phải là sự gò bó, mà là cây cầu dẫn tới tự do đích thực." with a large amber quote mark — keep, it's on-brand.
    - Primary CTA: full-width emerald pill "Vào màn hình chính & Thắp sáng ngay →" → navigates to Habits tab and triggers the light-today action for the first habit (or just lands on Habits — document choice).
    - Footer: "Mọi thiết lập luôn có thể điều chỉnh trong Cài đặt" (mono, muted).
    - Widget test: renders with the created habits; CTA navigates.

- [x] **STX-U024**: Onboarding state, routing and first-run detection
  - _Must-have · kind:architecture · depends on: STX-U020, STX-U021, STX-U022, STX-U023_
  - Acceptance criteria:
    - `AppSettings` (or a new `OnboardingState` in `SharedPreferences`) gains `onboardingCompleted: bool` (default false). If stored in Drift, schema v4 → v5 is required — prefer `SharedPreferences` to avoid a migration; document choice.
    - `AppRouter` / `AppShell` checks the flag on launch: if false and no habits exist → show onboarding; otherwise → Habits tab.
    - Completing or skipping onboarding sets the flag to true.
    - "Khôi phục dữ liệu" from U020 sets the flag to true after a successful import.
    - `DeleteAllDataUseCase` (U017) resets the flag to false so the user sees onboarding again.
    - Unit/widget tests: fresh install → onboarding; after completion → Habits; after delete-all → onboarding.

## Epic U-I - Quality

- [x] **STX-U025**: Localize all new strings (vi / en / ja)
  - _Must-have · kind:polish · depends on: STX-U007 … STX-U024_
  - Acceptance criteria:
    - New keys added under `overview.*`, `onboarding.*`, `journal.detail.*`, `settings.*` (new rows), `habits.*` (list screen), `common.*` (shared).
    - vi, en, ja have identical key sets (extend the existing key-parity test or script).
    - Tone: calm, warm, short, adult; no exclamation marks; no guilt on missed days; no "PRO", "AI", "cloud", "iCloud", "OLED Sync" strings anywhere.
    - Branding is "StarNyx" everywhere; no "Home Habits", "Journal Notes", "Overview List", "Habit Tracker", "LUMINESCENT TRACKER".
    - `pubspec.yaml` description remains accurate.

- [x] **STX-U026**: Visual QA pass against mockups
  - _Must-have · kind:test · depends on: STX-U007 … STX-U024_
  - Acceptance criteria:
    - Every screen in `docs/app_ui_redesign/` is compared side-by-side with the running app on a 390×844 (iPhone 14) and 320×568 (iPhone SE) viewport, at 1.0 and 2.0 text scale.
    - Discrepancies are either fixed or documented in the PR with a reason (e.g. dropped fake feature).
    - Screenshots attached to the PR for: Habits, Overview, Journal list, Journal detail, Settings, Backup, Create form, Edit form, Delete dialog, Onboarding ×4, Habit list.
    - No overflow, no clipped text, no dead buttons.

- [x] **STX-U027**: Tests and dead-code cleanup
  - _Must-have · kind:test · depends on: STX-U007 … STX-U024_
  - Acceptance criteria:
    - `flutter test` passes; new blocs/use cases have unit tests; new screens have widget tests for the happy path and empty/error states.
    - Removed: `ConstellationSwitcherSheet`, `HomeSwipeUpHint`, `CosmicBackground`, `AnimatedCosmicStarfield`, `AppSheetBackground`, `GradientOutlineButton` (if renamed), `ActiveStarnyxSpotlight` (if unused), `FirstRunWelcomeView` (replaced by onboarding), `WelcomeHeroIcon`.
    - `flutter analyze` clean; no unused imports; `dart format` applied.
    - `docs/ISSUES.md` R-section is untouched; U-section is ticked as issues complete.

---

# StarNyx UI Redesign: Issues (Nocturne · Zodiac)

Redesign the whole app to the **Nocturne** look: night-navy canvas, starlight-gold accent,
Space Grotesk headings + Inter body, and **the 12 zodiac signs as habit symbols**: each
habit picks a sign, and every lit day in the year grid is drawn with that sign's glyph.
Replaces the Obsidian Lumina look (black + emerald) from the U-section.

**Design source:**
- Canvas (interactive, source of truth): https://claude.ai/artifact/Wrg12jU7cdKEanqNADdWAs
- Screenshots (390×844 @2x): `docs/designs/01_home.png` … `08_onboarding_welcome.png`
- Exact CSS values per screen: `docs/designs/source/*.dc.html` (open in an editor; every size,
  color, radius and gap is inline in `style="…"`). When a value in an issue and the source
  disagree, the source wins.

| # | Screen | Screenshot | Source |
|---|--------|------------|--------|
| 1 | Home (Bầu trời) | `01_home.png` | `Main.dc.html` |
| 2 | Habit list | `02_habit_list.png` | `Habits.dc.html` |
| 3 | Overview | `03_overview.png` | `Overview.dc.html` |
| 4 | Journal list | `04_journal.png` | `Journal.dc.html` |
| 5 | Journal editor | `05_journal_editor.png` | `JournalEditor.dc.html` |
| 6 | Create / edit habit | `06_habit_form.png` | `HabitForm.dc.html` |
| 7 | Settings | `07_settings.png` | `Settings.dc.html` |
| 8 | Onboarding welcome | `08_onboarding_welcome.png` | `Onboarding.dc.html` |
| 9 | Splash | `09_splash.png` | `Splash.dc.html` |
| 10 | App icon (sizes, masks, monochrome) | `10_app_icon.png` | `AppIcon.dc.html` |
| 11 | Home, empty | `11_home_empty.png` | `HomeEmpty.dc.html` |
| 12 | Overview, empty | `12_overview_empty.png` | `OverviewEmpty.dc.html` |
| 13 | Journal, empty | `13_journal_empty.png` | `JournalEmpty.dc.html` |
| 14 | About | `14_about.png` | `About.dc.html` |
| 15 | Backup & import | `15_backup.png` | `Backup.dc.html` |
| 16 | Export: passphrase sheet | `16_backup_export_sheet.png` | `BackupExportSheet.dc.html` |
| 17 | Import: unlock sheet (error state) | `17_backup_import_sheet.png` | `BackupImportSheet.dc.html` |
| 18 | Language picker sheet (live preview) | `18_language_sheet.png`, `18b_language_sheet_preview_en.png` | `LanguageSheet.dc.html` |

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** N001 → N002 → N003 → N004 → N005 → N006 → N007 → N008 → N009 → N014 → N010 → N011 → N012 → N013 → N015 → N016 → N017 → N026 → N027 → N028 → N018 → N022 → N023 → N024 → N025 → N019 → N020 → N021. N018 + N022 (icon) can start any time in parallel since they do not depend on the token work.

**Ground rules (apply to every issue):**
- This is a visual redesign. Every existing feature stays working: past-7-days check-in via the selected date, year stepping, habit reorder, journal search / delete + undo / detail, mood, energy, sleep and tags, backup export/import with passphrase, delete-all, language, per-habit reminders, onboarding flow. Where a mockup omits a feature, keep the feature and style it with the new tokens; do not delete it.
- No fake data, no new cloud/AI/PRO features. Numbers in the mockups (12, 31, 74 %, 812 …) are placeholders for the real values the blocs already compute.
- Icons: Hugeicons `stroke-rounded` only (already a dependency). The 12 zodiac icons exist in `hugeicons` 4.4.0 as `HugeIconsStrokeRounded.strokeRoundedZodiac{Aries,Taurus,Gemini,Cancer,Leo,Virgo,Libra,Scorpio,Sagittarius,Capricorn,Aquarius,Pisces}`: use those, not the hand-drawn SVG paths in the mockup source. No emoji.
- Tone: calm, short, no exclamation marks, no guilt on missed days.
- Touch targets ≥ 44 px; text contrast ≥ 4.5:1 (all token pairs below pass on `#070A17`).

## Epic N-A - Design Tokens & Shared Widgets

- [x] **STX-N001**: Replace AppColors with the Nocturne palette
  - _Must-have · kind:architecture · depends on: —_
  - Design: all screens; `docs/designs/source/*.dc.html`
  - Files: `lib/core/constants/app_colors.dart`, `lib/app/theme/app_theme.dart`
  - Acceptance criteria:
    - `AppColors` exposes (names may vary, values must not):
      - Canvas `background #070A17`; `surfaceSunken #0B1022` (year-grid card); `surfaceLevel1 #0E1326` (cards, inputs, icon buttons); `surfaceLevel2 #151B33` (tiles inside cards); `surfaceActive #121833` (active habit card); `navBar rgba(17,22,44,0.92)`.
      - `track #1C2342` (progress tracks, heatmap empty, unselected energy); `dotMissed #2A3152`; `dotFuture #1A2040`.
      - Borders: `borderSubtle rgba(180,190,255,0.08)`, `border rgba(180,190,255,0.12)`, `borderStrong rgba(180,190,255,0.16)`.
      - Text: `textPrimary #EEF0FA`, `textSecondary #A3A9C6`, `textTertiary #7D85AA` (inactive nav icons, small labels), `textDisabled #4A5070`.
      - Accent `primary #F4C46A` (starlight gold), `onPrimary #1A1405`, `primarySoft` = primary @ 14–16 % (active nav pill, icon badges), glow = primary used as a blur shadow.
      - `info #6FD3E8` (privacy card, storage bar), `destructive #FF8FA3` (delete text).
    - `starnyxPresetColorHexes` = `['#F4C46A', '#B49CFF', '#6FD3E8', '#FF8FA3']` (gold, lavender, ice blue, rose); the localized names in `starnyx_form_color_card.dart` follow (`color_gold`, `color_lavender`, `color_ice`, `color_rose`). Colors already saved on existing habits are left untouched.
    - `AppTheme` `ColorScheme` is rebuilt from these tokens (primary gold, secondary lavender, tertiary ice, error rose, surface tiers); scaffold background `#070A17`.
    - Obsidian Lumina tokens with no Nocturne counterpart (`secondary #06B6D4`, `tertiary #F59E0B`, `violet`, `primaryGlow*`, emerald confirm buttons from commit 70e94a7) are removed; `flutter analyze` has no references left.

- [x] **STX-N002**: Typography: Space Grotesk headings + Inter body
  - _Must-have · kind:setup · depends on: STX-N001_
  - Files: `pubspec.yaml`, `assets/fonts/`, `lib/core/constants/app_fonts.dart`, `lib/app/theme/app_theme.dart`
  - Acceptance criteria:
    - Bundle Inter 400/500/600 (OFL, add `OFL-Inter.txt`) under `assets/fonts/`; no runtime font fetch.
    - `AppFonts.headline = 'Space Grotesk'` (already bundled), `AppFonts.body = 'Inter'`.
    - Type scale from the mockups:
      - Display year `44 / w700 / -1.5 tracking / height 1.0` (Home "2026").
      - Page title `32 / w700 / -0.8` (Tổng quan, Nhật ký, Cài đặt, Chòm sao của bạn).
      - Onboarding headline `36 / w700 / -1 / height 1.1`.
      - Metric `22 / w600` Space Grotesk (stat cards), ring value `24 / w700`.
      - Card title `16 / w600` Space Grotesk; button label `16 / w600` Space Grotesk.
      - Body `15–14 / w400` Inter, `height 1.5`; caption `13`; small `12`.
      - Section label (overline) `12 / w600 / +0.6 tracking / UPPERCASE` Inter, `textSecondary`. This replaces every JetBrains Mono label.
    - Numeric styles keep `FontFeature.tabularFigures()`.
    - All 27 `AppFonts.mono` usages and 10 `AppFonts.body` usages are migrated; then remove `JetBrainsMono-*` and `PlusJakartaSans-*` from `assets/fonts/` and `pubspec.yaml`.
    - Vietnamese diacritics render correctly in both families (check "Thắp hôm nay", "Bọ Cạp", "Xử Nữ").

- [x] **STX-N003**: Radii, sizes and shared widgets restyled to Nocturne
  - _Must-have · kind:polish · depends on: STX-N001, STX-N002_
  - Files: `lib/core/constants/app_radius.dart`, `app_size.dart`, `app_layout.dart`, `lib/core/widgets/*`
  - Acceptance criteria:
    - Radius tokens: `hero 24` (big cards: grid, ring, editor meta), `card 22` (habit card), `group 20` (settings groups, CTA, journal entry), `stat 18`, `input 16`, `tile 14` (symbol tiles, mood buttons), `pill 999`.
    - Sizes: `cta 56` height, `iconButton 44` (circle, `surfaceLevel1`), `symbolTile 48`, `swatch 44`, page horizontal padding `20`, top padding below safe area `12`.
    - `AppPrimaryButton`: 56 px, radius 20, gold fill, `onPrimary` label, glyph icon slot, shadow `0 8 28 -8 primary`. Variants:
      - **outline** (lit state): transparent fill, 1.5 px gold border, gold label;
      - **dashed** ("+ Thói quen mới");
      - **habit-colored** (form save uses the habit's color).
    - `AppCard` → `surfaceLevel1`, radius per token, no border by default; `AppSectionLabel` → overline style from N002.
    - `AppPageHeader` → 32 px title left, optional 44 px circle actions right.
    - `AppFilterChip` → 36 px pill. Selected: `#EEF0FA` fill with `#070A17` text. Unselected: transparent with `borderStrong` 1 px.
    - Segmented control (new, used by Overview): `surfaceLevel1` track with 4 px padding; selected segment gold fill with `onPrimary` text.
    - `AppProfileButton` → 44 px circle, `surfaceLevel1` + 1 px `border`, initial in Space Grotesk 15/600.
    - Switch theme: 52×32 track, white 26 px knob, on = accent (or habit color in the form), off = `dotMissed`.
    - `AppSheet`, confirm dialogs, snackbars and `InputDecorationTheme` (filled `surfaceLevel1`, radius 16, 1 px `border`, height 52) use the new tokens.
    - Widget smoke test renders each shared widget at 320 px width and 2.0 text scale without overflow.

## Epic N-B - Zodiac Symbols

- [x] **STX-N004**: Zodiac symbol catalog (HabitSymbols)
  - _Must-have · kind:architecture · depends on: —_
  - Design: `06_habit_form.png` (6×2 picker), `01_home.png` (glyph grid)
  - Files: `lib/core/constants/habit_symbols.dart`, `lib/core/utils/json_validation_utils.dart` (no change expected), tests
  - Acceptance criteria:
    - Add 12 keys in zodiac order: `aries`, `taurus`, `gemini`, `cancer`, `leo`, `virgo`, `libra`, `scorpio`, `sagittarius`, `capricorn`, `aquarius`, `pisces`, each mapped to its `strokeRoundedZodiac*` icon. Each key has a localized name: `starnyx_form.zodiac.<key>` = Bạch Dương, Kim Ngưu, Song Tử, Cự Giải, Sư Tử, Xử Nữ, Thiên Bình, Bọ Cạp, Nhân Mã, Ma Kết, Bảo Bình, Song Ngư (en: Aries…; ja: 牡羊座…).
    - `HabitSymbols.zodiac` (ordered list) is what the picker shows. The 22 legacy keys (`star`, `clover`, … `droplet`) **stay in `icons`** so existing habits and old backups keep rendering. Keys are a persisted data contract: never rename or remove them.
    - Default for a **new** habit = `aries` (or the user's choice; confirm in the PR). The fallback for **unknown** keys stays `star`.
    - Editing a habit whose key is legacy: the picker shows an extra leading tile "Hiện tại" with the legacy icon, selected, until the user picks a sign. Saving without choosing keeps the legacy key, so no silent data change.
    - `HabitSymbols.groups` and the `symbol_category_*` filter chips are removed; the zodiac set needs no categories.
    - No DB migration and no backup version bump: `icon` is already `TEXT` and import already accepts any string.
    - Every zodiac glyph is checked at 10 px and 12 px on `#0B1022` with glow; the screenshot sheet goes in the PR. If a glyph is illegible at 10 px, raise `strokeWidth` in `AppIcon` for small sizes (see STX-R001).
    - Tests: lookup of each zodiac key; unknown key falls back to `star`; legacy key still resolves; backup round-trip with `icon: "scorpio"`.

- [x] **STX-N005**: Onboarding templates and defaults use zodiac signs and new presets
  - _Should-have · kind:polish · depends on: STX-N001, STX-N004_
  - Files: `lib/features/onboarding/domain/onboarding_template.dart`, `starnyx_form_bloc.dart`
  - Acceptance criteria:
    - Templates get a sign and a Nocturne preset each (suggested):

      | Template | Sign | Color |
      |----------|------|-------|
      | `water` | `aquarius` | ice `#6FD3E8` |
      | `sleep` | `cancer` | rose `#FF8FA3` |
      | `reading` | `gemini` | lavender `#B49CFF` |
      | `move` | `sagittarius` | gold `#F4C46A` |
      | `gratitude` | `pisces` | gold `#F4C46A` |

    - Every template `colorHex` is one of the new `starnyxPresetColorHexes`.
    - The form's initial color is the first preset (gold); the initial symbol follows N004.

## Epic N-C - Navigation Shell

- [x] **STX-N006**: Floating pill bottom navigation
  - _Must-have · kind:feature · depends on: STX-N001, STX-N002, STX-N003_
  - Design: bottom of `01_home.png`, `02_habit_list.png`, `03_overview.png`, `04_journal.png`, `07_settings.png`; `nav` block in `Main.dc.html`
  - Files: `lib/app/shell/app_shell.dart` (`AppShellBottomNavBar`, `_AppShellNavDestination`)
  - Acceptance criteria:
    - The bar floats: 16 px from the left and right edges, 24 px above the bottom safe-area inset, 68 px tall, radius 34.
      - Fill `navBar`, keeping the existing `BackdropFilter` blur 20.
      - 1 px `border`.
      - Shadow `0 20 40 -14 rgba(0,0,0,0.9)` plus a 1 px inner top highlight `rgba(255,255,255,0.06)`.
    - Four destinations in order: Bầu trời (Habits/home), Tổng quan, Nhật ký, Cài đặt. Icons are Hugeicons 22 px: sparkles/star for Bầu trời, a chart for Tổng quan, a note for Nhật ký, settings for Cài đặt.
    - **Active** destination: a 52 px pill (radius 26), fill `primarySoft` (gold @ 14 %), gold icon, and the label inline at Space Grotesk 14/600. On top sits a 20×2 gold indicator bar with a gold glow (`blurRadius 10`).
    - **Inactive** destinations: a 52×52 circle with the icon only, colored `textTertiary`, and a `Semantics` label with the tab name (the label is not shown visually).
    - The active pill animates width/position between tabs (≈ 250 ms, `Curves.easeOutCubic`) and respects reduced motion (jump without animation).
    - Content scrolls under the bar. Each tab page adds bottom padding = `24 + 68 + 12 + safe area`.
    - A 132 px fade from transparent to `#070A17` (62 %) sits behind the bar, ignores pointers, and keeps the last row readable.
    - The bar fits at 320 px width and 2.0 text scale: the active label shrinks or ellipsizes, and never overflows.
    - The existing tab behavior is kept (IndexedStack state, back behavior, tests in the shell). Widget test: the tapped tab becomes active and the other three expose semantics labels.

## Epic N-D - Home (Bầu trời)

- [x] **STX-N007**: Home header: habit pill, profile button, year header
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `01_home.png` (top half), `Main.dc.html`
  - Files: `home_app_bar.dart`, `home_shell_view.dart`, `active_starnyx_home_view.dart`, `home_year_summary_row.dart`
  - Acceptance criteria:
    - Soft radial glow behind the header: a 520×360 ellipse centered at the top, about 160 px above it, fading from the habit color @ 14 % to transparent. Static; no starfield.
    - **Left — habit pill:** radius 999, `surfaceLevel1` with 1 px `border`, padding `6 12 6 6`. Inside:
      - a 32 px circle badge (habit color @ 16 %) holding the sign glyph 18 px in the habit color;
      - the habit title in Space Grotesk 15/600;
      - a chevron-down at 14 px.
      Tapping it opens the habit list (existing switch entry point).
    - **Right — profile button:** 44 px `AppProfileButton`, opens Settings (same as today).
    - **Year row:** "2026" at 44/700 on the left; prev/next 44 px icon buttons on the right. Next is disabled in `textDisabled` when it would pass the current year; same rule as today.
    - **Subtitle (14, `textSecondary`):** `{Sign name} · {N} ngôi sao đã thắp · {N} ngày còn lại`, with the sign name in the habit color w600. Uses the existing plural keys and a new `home.sign_and_lit` key. A legacy symbol shows the habit title instead of a sign name.
    - The "Hôm nay" reset pill from today's year row is kept and shown only when the selected date ≠ today, styled as a 32 px `AppFilterChip`.

- [x] **STX-N008**: Year grid: 21 columns, zodiac glyph per lit day, no month labels
  - _Must-have · kind:feature · depends on: STX-N004, STX-N007_
  - Design: `01_home.png` (grid card), `Main.dc.html` (`days` in `renderVals`)
  - Files: `home_star_grid.dart`, `home_grid_utils.dart`
  - Acceptance criteria:
    - Card: `surfaceSunken #0B1022`, radius 24, padding 16, 1 px `borderSubtle`, margin 20 at the sides.
    - `homeGridColumnCount` 18 → **21** (21 × 18 rows = 378 cells ≥ 365/366); gap 4; square cells. Leap years render 366.
    - **No month labels** (THG 1 / 4 / 7 / 10 / 12) under the grid or anywhere else.
    - Cell states (cell ≈ 11 px at 390 width):
      - **lit:** the sign glyph, 10 px, stroke in the habit color, with a glow (`BoxShadow`/`MaskFilter.blur` ≈ 2.5 px in the habit color);
      - **today, lit:** glyph 12 px plus a ring: 2 px gap in the card color, then a 1.5 px ring in the habit color, glow 4 px;
      - **today, not lit:** a 9 px circle outline, 1.5 px stroke in the habit color, no fill;
      - **missed** (past, on/after the start date, not lit): a 4 px dot `#2A3152`;
      - **future, and before the start date:** a 3 px dot `#1A2040`;
      - **selected** (when a past day is tapped): today's ring style on that cell, so the user sees which day the CTA acts on.
    - This replaces STX-R007's "missed = symbol @ 0.15 opacity" rule: missed days are dots now.
    - Lighting a day animates the glyph in (scale 0.6 → 1 plus a glow fade, ≈ 300 ms) and respects reduced motion. Reuse the existing bloom from STX-R008 if present.
    - Performance: 365 glyphs at 60 fps on a mid-range Android. Paint with one `CustomPainter`, or cache the glyph as a `Picture`/`ui.Image` per (sign, color), not 365 `HugeIcon` widgets. Profile-mode result goes in the PR.
    - Semantics: the grid announces "{lit} trên {days} ngày đã thắp trong năm {year}"; each cell keeps its existing tap/semantics behavior for date selection.

- [x] **STX-N009**: Stats cards, check-in CTA and journal shortcut
  - _Must-have · kind:feature · depends on: STX-N003, STX-N008_
  - Design: `01_home.png` (below the grid)
  - Files: `active_starnyx_home_view.dart`, `selected_date_bar.dart`, `home_year_summary_row.dart`
  - Acceptance criteria:
    - Three equal stat cards (grid with 10 gap, radius 18, `surfaceLevel1`, padding `12 14`): the value in Space Grotesk 22/600 above a 12 px `textSecondary` label: `ngày liền` (current streak), `tốt nhất` (best streak), `tỉ lệ` (completion %). Total lit moved to the subtitle in N007.
    - CTA row (16 px below): the primary 56 px button (flex) with the sign glyph 20 px and the label, plus a 56×56 square button (radius 20, `surfaceLevel1`, 1 px `border`, pencil icon) that opens the journal editor for the selected date.
    - CTA states reuse the existing keys:
      - today not lit: filled gold, "Thắp hôm nay";
      - today lit: outline, "Đã thắp hôm nay";
      - past day selected: "Thắp ngày này" / "Đã thắp ngày này";
      - blocked (future / before start / older than 7 days): disabled, with the existing reason text as a 13 px caption under the row.
    - The CTA fill uses the **habit color** (gold in the mockup); text on it stays `onPrimary #1A1405` and must pass 4.5:1 for all 4 presets. Custom colors that fail fall back to `textPrimary` on an outline button.
    - The separate `SelectedDateBar` pill is folded into this row: the date it shows moves into the CTA label ("Thắp ngày 08/12") when a non-today day is selected.
    - Haptic + snackbar behavior unchanged.

## Epic N-E - Habit List

- [x] **STX-N010**: Habit list ("Chòm sao của bạn")
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `02_habit_list.png`, `Habits.dc.html`
  - Files: `lib/features/habits/presentation/pages/habit_list_page.dart`
  - Acceptance criteria:
    - Top row: a back 44 px circle on the left; the existing edit/reorder toggle ("Sửa thứ tự" / "Xong") as a text button on the right.
    - Title "Chòm sao của bạn" (32/700); subtitle `Chạm để chuyển · Hôm nay đã thắp {done} / {total}`, which reuses the `habits.footer` data.
    - Habit cards (gap 10, radius 22, padding `14 16`):
      - a 44 px badge (radius 14, habit color @ 13 %) with the sign glyph 22 px in the habit color;
      - the title in Space Grotesk 16/600;
      - meta at 13 px: `{Sign name} · {N} ngày liền`, or "chưa có chuỗi" when there is none;
      - on the right, a 7-day strip of 6 px dots, lit = habit color with glow, missed = `#2A3152`, oldest left.
    - The active habit card uses `surfaceActive #121833` plus a 1 px border in the habit color @ 40 %. Others use `surfaceLevel1` plus `borderSubtle`.
    - Last item: a dashed 56 px "+ Thói quen mới" button (1.5 px dashed gold @ 45 %, gold label) that opens the create form.
    - Reorder mode keeps the existing drag handles/semantics, restyled; tapping a card in normal mode selects it and returns to Home (existing behavior).
    - Empty and error states use the restyled `AppEmptyState` / `AppErrorState`.

## Epic N-F - Overview

- [x] **STX-N011**: Overview: segmented range, ring card, discipline matrix, per-habit bars
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `03_overview.png`, `Overview.dc.html`
  - Files: `lib/features/overview/presentation/pages/overview_page.dart`
  - Acceptance criteria:
    - Header row: "Tổng quan" 32/700 on the left; segmented control Tuần / Tháng / Năm on the right (N003), wired to the existing weekly/monthly/yearly data.
    - Ring card (radius 24, padding 18):
      - a 112 px ring, stroke 10, track `#1C2342`, progress gold with a round cap starting at 12 o'clock;
      - the % in the center at 24/700;
      - on the right: the overline "TỶ LỆ HOÀN THÀNH", then `Đã thắp {lit} / {total} ngày` at 14 px, then two metrics: longest streak and total lit (Space Grotesk 20/600 with 12 px labels).
      The ring animates to its value on first show and respects reduced motion.
    - "Ma trận kỷ luật" card: title 16/600 with the year on the right at 12 px.
      - Heatmap of 26 columns × 14 rows (364 + leftover days; gap 3, radius 2).
      - Four levels: `#1C2342`, gold @ 30 %, gold @ 60 %, gold; future days `#121833`.
      - Legend "Ít ■■■■ Nhiều" aligned right.
      - Each cell keeps the existing `overview.heatmap_cell` semantics.
    - "THEO TỪNG THÓI QUEN" (overline) rows, one per habit:
      - the sign glyph 16 px in the habit color;
      - the title at 13 px, ellipsized, width 104;
      - an 8 px bar (track `#1C2342`, fill habit color);
      - the % on the right at 13 px `textSecondary`.
      Tapping a row selects that habit and opens Home (optional, document the choice).
    - Empty/error states restyled; nothing hidden behind the floating nav (bottom padding from N006).

## Epic N-G - Journal

- [x] **STX-N012**: Journal list
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `04_journal.png`, `Journal.dc.html`
  - Files: `journal_page.dart`, `journal_metadata.dart`
  - Acceptance criteria:
    - Header: "Nhật ký" 32/700 plus a 44 px search circle on the right that opens the existing in-page search (search field and close button restyled with the input theme).
    - Habit filter chips (36 px, N003): "Tất cả" plus one chip per habit, wired to the existing habit filter / `switch_habit` behavior.
    - Quick-compose card:
      - radius 22, `surfaceLevel1`, 1 px border gold @ 25 %;
      - a 36 px gold-soft badge with a pencil icon, and the placeholder "Viết vài dòng về hôm nay..." in `textSecondary`;
      - tapping it opens the full editor (N013) for today. It replaces the inline text field plus send button; if the inline field is kept, it must look identical when idle.
    - Entries form a timeline:
      - a 44 px date column on the left: day at Space Grotesk 22/600, month as an overline at 11 px, e.g. "THG 12";
      - an entry card (radius 20, padding `14 16`);
      - card header at 12 px: the habit's sign glyph 14 px with glow, the habit name, and the mood pill (radius 999, `#1C2342`) on the right when a mood is set;
      - text at 14 px, height 1.5, `maxLines` 4 with the existing "Xem thêm".
    - Swipe/long-press delete plus undo snackbar unchanged; tapping opens the detail page.
    - Empty state: the existing `journal.empty_*` copy with a sign glyph illustration instead of a generic icon.

- [x] **STX-N013**: Journal editor and detail restyle
  - _Must-have · kind:feature · depends on: STX-N003, STX-N012_
  - Design: `05_journal_editor.png`, `JournalEditor.dc.html`
  - Files: `journal_editor_page.dart`, `journal_detail_page.dart`
  - Acceptance criteria:
    - Top bar: close (×) 44 px circle on the left; centered title "Ghi chép mới" / "Chỉnh sửa ghi chép" at Space Grotesk 16/600; the "Lưu" gold pill (44 px, padding 0 20) on the right.
    - Context line at 13 px `textSecondary`: the sign glyph 14 px with glow, then `{habit} · {weekday, dd/MM} · Sao #{n}` (n = completion count, as `journal.detail_lumen`).
    - Body: a borderless multi-line field, Space Grotesk 22, height 1.4, placeholder "Hôm nay thế nào?", min height 150, which grows with content.
    - Meta card (radius 24, padding 16, gap 18):
      - **CẢM XÚC:** a 2×2 grid of 44 px mood buttons (radius 14). Selected: gold-soft fill, 1 px gold border, gold text. Unselected: `surfaceLevel2`. Tapping the selected mood clears it.
      - **NĂNG LƯỢNG:** five 44 px segments (radius 12) in a row. Segments ≤ value are gold with opacity stepping up (0.48 → 1.0); the rest are `#1C2342`. Each has the `journal.energy_level_semantics` label.
      - **Last row:** two 48 px buttons. "Giấc ngủ" opens the existing sleep picker and shows `7h 30m` on the right. "+ Từ khóa" (dashed) opens the existing tag input; existing tags show as removable chips above this row.
    - Discard-changes confirm (`confirm_discard.dart`) unchanged.
    - **Detail page:** same tokens; header like the editor with edit/delete actions. Mood, energy, sleep and tags are shown read-only in the same meta card style. Stats ("Duy trì liên tục") as stat cards like Home N009.

## Epic N-H - Habit Form

- [x] **STX-N014**: Create / edit habit form with zodiac picker
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `06_habit_form.png`, `HabitForm.dc.html`
  - Files: `starnyx_form_page.dart`, `starnyx_form_header.dart`, `starnyx_form_symbol_picker.dart`, `starnyx_form_color_card.dart`, `starnyx_form_start_on_card.dart`, `starnyx_form_reminder_card.dart`, `starnyx_form_pill_text_field.dart`
  - Acceptance criteria:
    - Header: close 44 px circle on the left; centered "Thói quen mới" / "Sửa thói quen".
    - Preview card (112 px tall, radius 24, `surfaceSunken`, 1 px `borderSubtle`): seven slots centered, gap 10. Pattern lit, lit, missed (6 px dot), lit, lit, lit, today (larger). Lit glyphs are 15 px, today is 22 px, all in the selected color with glow. It updates live with sign and color.
    - TIÊU ĐỀ: a 52 px input (radius 16). The description field from today is kept below it in the same style (it is not in the mockup; do not drop it).
    - MÀU SẮC: four 44 px swatches. The selected one gets a ring: 3 px gap in the page color, then a 2 px ring in the swatch color. A fifth dashed "+" circle opens the existing custom color picker sheet.
    - **BIỂU TƯỢNG · {Sign name}:**
      - the label shows the selected sign name in the selected color;
      - a 6-column × 2-row grid of the 12 zodiac tiles (48 px tall, radius 14, gap 8);
      - selected tile: fill = color @ 15 %, 1 px border and glyph in the color;
      - unselected tile: `surfaceLevel1` with the glyph in `textSecondary`;
      - the group behaves as a radio group, with `Semantics(selected:)` and the sign name as the label;
      - a legacy-symbol habit gets the extra "Hiện tại" tile (N004).
    - Settings group (radius 20, `surfaceLevel1`, 52 px rows, 1 px divider): "Ngày bắt đầu" with the value on the right, which opens the existing Cupertino picker; "Nhắc lúc {time}" with a switch (on = habit color). Tapping the time opens the existing time picker. Existing validation messages show under the row at 12 px, colored `destructive`.
    - Save CTA pinned to the bottom (padding `0 20 34`): 56 px, filled with the **selected habit color**, label "Lưu thói quen" / "Cập nhật thói quen". The label color is chosen for ≥ 4.5:1 against the fill.
    - Edit mode: "Xóa thói quen" as a `destructive` text button above the CTA, with the existing confirm dialog restyled.
    - Bloc/widget tests updated: picking a sign updates the preview and saves the key; the legacy key is kept when no sign is picked.

## Epic N-I - Settings

- [x] **STX-N015**: Settings, backup and about restyle
  - _Must-have · kind:feature · depends on: STX-N003_
  - Design: `07_settings.png`, `Settings.dc.html`
  - Files: `settings_page.dart`, `backup_page.dart`, `about_page.dart`
  - Acceptance criteria:
    - Title "Cài đặt" 32/700.
    - Privacy card (radius 24, padding 16):
      - a 44 px badge with an ice @ 14 % fill and a shield-check icon in ice;
      - text at 13 px, height 1.45: **"Mọi dữ liệu nằm trên máy."** (`textPrimary` w600), then "Không tài khoản, không theo dõi, không gửi đi đâu." Both strings are new localized keys.
    - "TÙY CHỌN CHUNG" group:
      - "Nhắc nhở" row with a switch (accent), wired to `SetAllRemindersEnabledUseCase`. The existing "next reminder at …" / "off" subtitle is kept as a 12 px second line;
      - "Ngôn ngữ" row with the current language and a chevron, which opens the existing language picker.
    - "DỮ LIỆU & LƯU TRỮ" group:
      - "Xuất bản sao lưu" and "Nhập bản sao lưu": 64 px rows with title + 12 px hint + chevron. They open the existing export/import flows (passphrase dialogs, privacy warning) unchanged;
      - a storage row: `Dung lượng` and `{habits} thói quen · {checkins} sao · {journal} ghi chép` from `StorageStats`, plus a 6 px bar in ice.
    - Last group:
      - "Giới thiệu StarNyx" with `v{version}` and a chevron (`package_info_plus`);
      - "Xóa toàn bộ dữ liệu" in `destructive` text, which opens the existing double-confirm flow.
    - `backup_page.dart`, `about_page.dart` and the backup dialogs: see STX-N027.

## Epic N-J - Onboarding

- [x] **STX-N016**: Onboarding welcome with zodiac wheel
  - _Must-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `08_onboarding_welcome.png`, `Onboarding.dc.html`
  - Files: `onboarding_welcome_page.dart`, `onboarding_widgets.dart`
  - Acceptance criteria:
    - Top row: "BƯỚC 1 / 3" overline on the left; "Bỏ qua" text button (44 px) on the right, wired to the existing skip.
    - Lavender radial glow behind the hero: 600×480, `#B49CFF` @ 16 % to transparent, about 120 px above the top.
    - Zodiac wheel (300 px tall, `CustomPainter`):
      - outer circle r 138 with a 1 px `borderSubtle` stroke;
      - a dashed inner circle r 86 (dash 2, gap 6);
      - a center disc r 46 in gold @ 10 % with a filled 4-point sparkle in gold;
      - the 12 zodiac glyphs (24 px, stroke `#5A6188`) on r 112, starting with Aries at 12 o'clock and going clockwise;
      - one sign highlighted in gold with glow: Pisces in the mockup, or cycling slowly through the signs every ~2 s when motion is allowed.
    - Headline 36/700: "Mỗi ngày bạn làm được, một ngôi sao sáng lên."
    - Body 15 px `textSecondary`: "Mỗi thói quen mang một cung hoàng đạo do bạn chọn. Ngày nào làm được, cung ấy sáng lên trên bầu trời của riêng bạn."
    - Three wrap-chips (32 px, `surfaceLevel1`, 1 px `border`): "Hoàn toàn offline", "Không tài khoản", "Không theo dõi".
    - CTA pinned at the bottom: gold 56 px "Bắt đầu chòm sao đầu tiên", which goes to the template picker. The existing "restore from backup" entry is kept as a secondary text button under the CTA if it exists today.
    - Fits 320×568 at 1.0 scale: the wheel scales down (min 200 px) before any text is clipped.

- [x] **STX-N017**: Restyle onboarding template picker, reminder and complete pages
  - _Should-have · kind:polish · depends on: STX-N005, STX-N016_
  - Design: no dedicated mockup. Derive from `06_habit_form.png` (tiles, rows), `02_habit_list.png` (cards) and `08_onboarding_welcome.png` (header, CTA).
  - Files: `onboarding_template_picker_page.dart`, `onboarding_reminder_page.dart`, `onboarding_complete_page.dart`
  - Acceptance criteria:
    - **Template picker:**
      - template cards look like the habit-list cards (N010): sign badge, title, description, and the tag/duration as a 12 px caption;
      - selected = `surfaceActive` plus a habit-color border and a check at the right;
      - category chips use `AppFilterChip`; the "ĐÃ CHỌN x / 3" counter uses the overline style;
      - the CTA "Tiếp tục thiết lập (n)" is gold 56 px.
    - **Reminder page:** one 52 px row per selected habit, as in the form's settings group: the sign glyph, the title, the time on the right, and a switch. The time picker is the existing one.
    - **Complete page:**
      - the hero is the mini zodiac wheel from N016, with the user's first habit sign lit;
      - "Đã sẵn sàng" headline, no exclamation;
      - one 52 px row per created habit with its glyph and the reminder time;
      - gold CTA to Home.
    - Copy: replace the Obsidian-era wording that no longer fits ("Khởi tạo nền tảng", "kiến tạo chu kỳ tích cực", "BƯỚC VÀO KỶ NGUYÊN MỚI") with the calmer tone of N016; strings in vi/en/ja.

## Epic N-M - Empty States & Secondary Screens

- [x] **STX-N026**: Empty states for Home, Overview and Journal
  - _Must-have · kind:feature · depends on: STX-N007, STX-N011, STX-N012_
  - Design: `11_home_empty.png`, `12_overview_empty.png`, `13_journal_empty.png`; sources `HomeEmpty.dc.html`, `OverviewEmpty.dc.html`, `JournalEmpty.dc.html`
  - Files: `home_body_builder.dart` / `home_shell_view.dart` (no-habit branch), `overview_page.dart`, `journal_page.dart`, `lib/core/widgets/app_empty_state.dart`
  - Acceptance criteria:
    - **Home: no habits** (replaces today's no-habit view; the floating nav stays):
      - **Header:** a gold 18 px sparkle with "StarNyx" in Space Grotesk 18/700 on the left, instead of the habit pill; the profile button on the right.
      - **Year block:** "2026" at 44/700 with the subtitle `365 ngôi sao đang chờ được thắp`. The number is the real day count, so 366 in a leap year.
      - **Grid card:** the same card as N008 (21 columns), every cell a 3 px `#1F2648` dot. In its center sits a 96 px soft gold radial disc (22 % → 4 %) with a 40 px outlined gold sparkle (stroke 1.6).
      - **Text:** title "Bầu trời còn trống" at 24/700; body at 14/1.5 `textSecondary`, centered: "Tạo thói quen đầu tiên và chọn cung hoàng đạo cho nó. Mỗi ngày làm được, cung ấy sẽ sáng lên."
      - **CTA:** gold 56 px "+ Tạo thói quen đầu tiên", which opens the create form (N014).
    - **Overview: no habits** (`overview.empty_*`). The segmented range control is hidden. The real layout is shown as a quiet "ghost":
      - the ring card with an empty `#1C2342` track plus a dotted inner ring (`#2A3152`, dash 2 / gap 7), "0%" in `textTertiary`, "Chưa có ngôi sao nào" and two `0` metrics;
      - the "Ma trận kỷ luật" card in `textSecondary` with 7 rows × 26 columns of `#151B33` cells;
      - then the title "Chưa có gì để thống kê" (22/700), a body explaining what will appear, and a gold "+ Tạo thói quen" CTA to the form.
      - The same empty view shows when habits exist but nothing has been lit yet, with the CTA changed to "Thắp hôm nay" going to Home. Pick one and document it.
    - **Journal: habits exist, no entries:**
      - the header without the search button (nothing to search); the habit chips and the compose card as in N012;
      - an 88 px soft gold disc with a 36 px open-book icon and a 12 px sparkle at its top-right;
      - the title "Chưa có gì được ghi lại" (22/700) and the existing `journal.empty_message`;
      - "GỢI Ý ĐỂ BẮT ĐẦU" (overline) with 3 prompt rows (48 px, radius 16, `surfaceLevel1`, chevron):
        - "Hôm nay điều gì khiến bạn thấy bình an?"
        - "Một việc nhỏ bạn đã làm tốt hôm nay"
        - "Điều bạn muốn nhớ về ngày này"
        Tapping a prompt opens the editor (N013) with the prompt as placeholder/first line. A filtered habit with no entries shows the same view.
    - **Journal: no habits at all:** keep today's behavior (point to creating a habit), styled like the Overview empty state.
    - All new strings localized (vi/en/ja, STX-N019). Each empty view fits 320×568 at 2.0 text scale by scrolling, with nothing hidden behind the floating nav.
    - Widget tests: each empty view renders and its CTA navigates.

- [x] **STX-N027**: About page, backup page and backup sheets
  - _Must-have · kind:feature · depends on: STX-N003, STX-N015, STX-N016 (wheel painter)_
  - Design: `14_about.png`, `15_backup.png`, `16_backup_export_sheet.png`, `17_backup_import_sheet.png`; sources `About.dc.html`, `Backup.dc.html`, `BackupExportSheet.dc.html`, `BackupImportSheet.dc.html`
  - Files: `about_page.dart`, `backup_page.dart`, the export/import passphrase dialogs and confirm dialogs used by the backup flow
  - Acceptance criteria:
    - **About (`about_page.dart`):**
      - **Header:** a back 44 px circle, then "Về StarNyx" in Space Grotesk 16/600 beside it.
      - **Hero:** a soft gold glow, the mini zodiac wheel (≈ 148 px, the N016 painter, Pisces lit) and "StarNyx" at 28/700. Below it, `Phiên bản {version} ({build})` at 13 px `textSecondary`, from `package_info_plus`.
      - **Three cards** (radius 20, padding 16, gap 10), each with a 40 px tinted badge (radius 12), a title at 16/600 and body at 13/1.5 `textSecondary`:
        - Sứ mệnh: sparkle icon, gold;
        - Quyền riêng tư là trên hết: shield-check icon, ice;
        - **Bầu trời của riêng bạn**: moon icon, lavender. This replaces `about_experience_*`, whose copy talks about "đen tuyền / OLED" and no longer fits; new copy: "Mỗi thói quen mang một cung hoàng đạo. Ngày nào làm được, cung ấy sáng lên trên nền trời đêm dịu mắt cho những buổi tối muộn."
      - **Footer** `about_made_with` at 12 px `textTertiary`, centered, pinned to the bottom. The page scrolls on small screens.
    - **Backup page (`backup_page.dart`):**
      - **Header:** a back 44 px circle; title "Sao lưu & Nhập dữ liệu" at 30/700 (it may wrap to 2 lines); intro at 14 px "StarNyx không sao lưu tự động. Hãy xuất một tệp và giữ nó ở nơi an toàn."
      - **Export card** (radius 24, padding 18):
        - a gold 44 px badge with an upload icon, the title "Xuất bản sao lưu" at 17/600, and a hint;
        - a row of 3 mini stats from `StorageStats`: thói quen / lượt thắp / ghi chú (Space Grotesk 18/600 on `surfaceLevel2`, radius 14);
        - a gold 52 px CTA that opens the export sheet.
      - **Import card:**
        - a lavender badge with a download icon, title and hint;
        - a rose warning box (rose @ 8 % fill, `#FFC2CD` text, warning icon): "Mọi thói quen, lượt thắp và ghi chú hiện tại trên máy sẽ bị thay thế.";
        - an outline 52 px "Chọn tệp sao lưu" button that opens the existing file picker.
      - **Footer:** a privacy note at 12 px `textTertiary`.
      - With 0 habits, the export CTA stays enabled (exporting an empty backup is valid) unless the codec refuses it; keep today's behavior.
    - **Export sheet** (replaces the passphrase dialog + the privacy-warning dialog):
      - **Sheet shell:** a modal bottom sheet, radius 28 at the top, fill `#11162C`, 1 px top border, a 36×4 handle, a 60 % scrim, and padding `10 20 34`.
      - **Title and text:** "Bảo vệ bản sao lưu" at 22/700, then a 14 px explainer.
      - **Encryption toggle row:** 56 px, lock icon, "Mã hóa bằng mật khẩu", switch. **On by default.** Off hides the two fields and changes the CTA to "Xuất không mã hóa".
      - **Two password fields:** MẬT KHẨU with a show/hide eye button (44 px) and a gold border when focused; XÁC NHẬN MẬT KHẨU with an ice check icon when the two match. On a mismatch, the existing `backup_passphrase_mismatch` shows in rose under the field and the CTA is disabled.
      - **Info box:** gold @ 8 % with the privacy warning, short form. This folds `backup_privacy_warning_*` into the sheet, so the second dialog is removed.
      - **Buttons:** "Hủy" (outline, flex 1) and a gold CTA (flex 2), "Xuất bản đã mã hóa" or "Xuất không mã hóa", which runs the existing export with or without the passphrase. The share sheet and success snackbar are unchanged.
    - **Import sheet** (replaces `import_confirm_*` + `backup_import_passphrase_*` dialogs):
      - **After a file is picked:** the sheet shows a 52 px lavender lock badge, the title "Mở khóa bản sao lưu" and the existing message.
      - **File row:** file icon, the picked file name ellipsized, and an "Đã mã hóa" tag.
      - **Password field:** a show/hide eye button. A wrong passphrase gives a 1.5 px rose border, `aria-invalid`, and the existing error message under it. The sheet stays open and keeps focus.
      - **Warning box:** the rose box with `import_confirm_message`.
      - **Buttons:** "Hủy" and a gold "Mở khóa & nhập".
      - **Unencrypted file:** the same sheet without the password field, with the CTA "Nhập", so the replace confirmation is always shown exactly once.
      - **On success:** the existing post-import flow (reminder permission ask from commit c05500b, onboarding flag) and then Home.
    - Keyboard: the sheets move above the keyboard (`viewInsets`); the CTA stays visible at 320×568.
    - Tests:
      - export: toggle on/off changes the CTA; a mismatch disables it;
      - import: a wrong passphrase shows the error and keeps the sheet open; the unencrypted path skips the field;
      - About shows the version from a mocked `PackageInfo`.

- [x] **STX-N028**: Language picker sheet with live preview
  - _Should-have · kind:feature · depends on: STX-N003, STX-N004_
  - Design: `18_language_sheet.png` (current language), `18b_language_sheet_preview_en.png` (another language picked), `LanguageSheet.dc.html` (interactive on the canvas)
  - Files: `settings_page.dart` (`_showLanguagePicker`, `_LanguageOption` → new `language_sheet.dart`), `lib/core/widgets/app_sheet.dart`
  - Acceptance criteria:
    - **Sheet shell:**
      - radius 32 at the top, fill `#0D1229`, 1 px top border `border`, shadow `0 -30 60 -20 rgba(0,0,0,0.8)`, a 62 % scrim, padding `10 20 34`;
      - a soft gold radial glow (460×300, gold @ 12 %) clipped at the top of the sheet; a 36×4 handle.
    - **Everything in the sheet except the tiles follows the language that is _selected_, not the app locale.** This is the core of the design: picking a language previews it before it is applied.
      - Load the three translation maps once, or keep a small const map of the ~10 strings involved.
      - Mark each text with its locale (`Text(locale:)`) so CJK glyphs render with the right font.
    - **Header (centered):** the title (Ngôn ngữ / Language / 言語) at Space Grotesk 24/700; the subtitle at 13 px `textSecondary`: "Áp dụng ngay cho ứng dụng và lời nhắc." / "Applies to the app and reminders right away." / "アプリとリマインダーにすぐ反映されます。".
    - **Preview card** (radius 24, `#070A17`, 1 px `borderSubtle`, padding 14, gap 12):
      - **Overline:** XEM TRƯỚC / PREVIEW / プレビュー, at 11/600 with +1 tracking in `textTertiary`.
      - **Notification mock:** radius 16 on `rgba(180,190,255,0.07)`; a 30 px app-icon tile; "StarNyx" at 12/600 with the time on the right; one line of the real reminder copy (`home.reminder_body` with the **active habit's** title, ellipsized).
      - **Habit row:**
        - a 40 px gold-soft badge with the active habit's sign glyph;
        - the habit title in Space Grotesk 15/600;
        - meta at 12 px: `{sign name} · {streak}` in that language;
        - on the right, the last 7 days as 10 px glyphs (lit = habit color with glow, missed = `#2A3152`).
        Real data for the active habit. With no habits, use a sample habit in each language: "Thiền 10 phút" / "10-min meditation" / "瞑想10分".
      - **Button mock:** a 44 px gold pill with the glyph and the "Thắp hôm nay" / "Light today" / "今日を灯す" label. It is not tappable (`ExcludeSemantics` + `IgnorePointer`).
    - **Language tiles:** a 3-column grid, gap 10; each tile min height 112, radius 20, padding `14 8 12`, centered column, gap 8.
      - **Content:** a 40 px round flag (`assets/icons/{vn,us,jp}.png`); the name in its own language at Space Grotesk 15/600; the code tag VI / EN / JA at 11/600 with +1 tracking. The tile of the **current** app language shows a `●` before its code.
      - **Selected tile:** gold @ 10 % fill, 1.5 px gold border, a glow shadow `0 10 30 -14 gold`, and a 1.5 px gold ring around the flag (2 px gap). The code tag turns gold.
      - **Unselected tile:** `#11173A` fill with a 1.5 px `border`; code tag in `textTertiary`.
    - **CTA** (56 px, radius 20):
      - selected == current: an outline button "Đang dùng Tiếng Việt" / "English is in use" / "日本語を使用中", which just closes the sheet;
      - selected ≠ current: a gold button "Dùng Tiếng Việt" / "Use English" / "日本語にする", which calls `setLocale`, runs `SyncNotificationsUseCase.rebuildAllFromLocalData()` (as today) and closes the sheet.
    - **Behavior change:** tapping a tile now only **selects and previews**; the CTA applies. Today a tap applies immediately. Dismissing the sheet (swipe or scrim) applies nothing.
    - Motion: the preview texts cross-fade (150 ms) when the selection changes; reduced motion = instant.
    - Semantics: the tiles are a radio group (`selected`, label = native name + code); the preview card is grouped with the label "Xem trước" so screen readers do not read every mock string.
    - Layout fits 320×568 and 2.0 text scale by scrolling inside the sheet. At 320 px the tiles keep 3 columns; names may wrap to 2 lines.
    - The keys `settings-language-picker` / `settings-language-row` are kept; add `language-tile-{code}` and `language-apply`.
    - Widget tests:
      - the current locale tile is selected and the CTA is the outline state;
      - tapping EN updates the preview strings to English without changing `context.locale`;
      - tapping the CTA switches the locale, calls rebuild, and closes the sheet;
      - dismissing does not change the locale.

## Epic N-K - App Icon & Splash

Design: `docs/designs/09_splash.png`, `docs/designs/10_app_icon.png`; sources `docs/designs/source/Splash.dc.html`, `AppIcon.dc.html`, and the canvas.

**The mark** = the onboarding zodiac wheel (STX-N016), drawn in a 1024×1024 box:
- center: a 4-point gold sparkle (`#F4C46A`, ≈ 276 px tip to tip) on a gold @ 10 % disc r 140, with a soft gold radial glow r 200;
- a dashed ring at r 232 (`#B4BEFF` @ 18 %, dash 6 / gap 18); an outer ring at r 420 (`#B4BEFF` @ 16 %, 5 px);
- the 12 zodiac glyphs, ≈ 96 px each, on r 330: Aries at 12 o'clock, then clockwise; stroke `#7D85AA`; Pisces in gold with a glow r 70;
- launcher background: a radial gradient `#1D2350` (center, 40 % from the top) → `#070A17`, with 5 faint stars `#EEF0FA` @ 55 %.

**Simplified mark** (where glyphs cannot be read: notification icon, Android themed icon): a ring r 330 (56 px stroke), a dot r 64 at 12 o'clock and the sparkle, white on transparent.

- [x] **STX-N018**: Export brand assets (master SVG + PNG set)
  - _Must-have · kind:setup · depends on: —_
  - Files: new `assets/brand/` (sources), the replacements for `assets/logo.png`, `assets/splash.png` and `assets/splash_background.png`
  - Acceptance criteria:
    - `assets/brand/starnyx_wheel.svg` is the mark as a clean SVG.
      - The glyphs use the **Hugeicons** `zodiac-*` stroke-rounded paths (same as in-app, STX-N004), not the hand-drawn paths in the mockup source.
      - No `<filter>`; glows are radial gradients so every exporter renders them the same.
    - `assets/brand/starnyx_mark_mono.svg` is the simplified mark.
    - PNG exports, committed next to the SVGs, each regenerated by one documented command, e.g. `rsvg-convert` or headless Chrome, with the command in `assets/brand/README.md`:

      | File | Size | Content |
      |------|------|---------|
      | `icon_1024.png` | 1024×1024 | Opaque. Gradient background + mark. iOS + Play Store. |
      | `icon_background_1024.png` | 1024×1024 | Opaque. Gradient + stars only (adaptive background). |
      | `icon_foreground_1024.png` | 1024×1024 | Transparent. Wheel scaled to fit a ≤ 640 px circle, so it sits inside the adaptive 66 dp safe zone (66/108 × 1024 ≈ 626 px). |
      | `icon_monochrome_1024.png` | 1024×1024 | Transparent. Simplified mark, white, inside the same ≤ 640 px circle (Android 13 themed icon). |
      | `splash_wheel.png` | 1040×1040 | Transparent. Wheel at 4× of 260 pt (native splash image). |
      | `splash_android12.png` | 1152×1152 | Transparent. Wheel inside a 768 px circle (Android 12 icon without background). |
    - The old assets are removed once nothing references them: `assets/logo.png`, `assets/splash.png`, `assets/splash_background.png`. The `assets/` list in `pubspec.yaml` is updated only if a PNG is used at runtime (N024 draws the wheel in Flutter, so normally none is).
    - Visual check at 1024, 180, 60 and 40 px is attached to the PR. The glyphs may read as texture at ≤ 60 px (accepted); the sparkle and ring must stay crisp.

- [x] **STX-N022**: Regenerate the launcher icon (iOS + Android adaptive + themed)
  - _Must-have · kind:polish · depends on: STX-N018_
  - Files: `flutter_launcher_icons.yaml`, `android/app/src/main/res/mipmap-*`, `mipmap-anydpi-v26/launcher_icon.xml`, `values/colors.xml`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/`
  - Acceptance criteria:
    - `flutter_launcher_icons.yaml`:

      | Key | Value |
      |-----|-------|
      | `image_path` | `assets/brand/icon_1024.png` |
      | `adaptive_icon_background` | `assets/brand/icon_background_1024.png` (the gradient is part of the look; a flat `#070A17` is acceptable if the image background misbehaves on a launcher; document it) |
      | `adaptive_icon_foreground` | `assets/brand/icon_foreground_1024.png` |
      | `adaptive_icon_monochrome` | `assets/brand/icon_monochrome_1024.png` |
      | `remove_alpha_ios` | `true` |

      The `16%` inset in `launcher_icon.xml` is dropped or recomputed, because the foreground PNG already carries the safe-zone padding. The wheel must not be shrunk twice.
    - `values/colors.xml` `ic_launcher_background` = `#070A17`.
    - Optional iOS 18 variants, if the plugin version supports them: dark = mark on transparent; tinted = grayscale of it. Skipped variants are documented in the PR.
    - Regenerated with `fvm dart run flutter_launcher_icons`; all generated files are committed.
    - Checked on a device or emulator:
      - Android under circle, squircle and rounded masks (Pixel launcher and one OEM launcher if available);
      - Android 13+ with themed icons on;
      - iOS home screen in light and dark mode.
      Screenshots go in the PR and should match `10_app_icon.png`.
    - The wheel never touches the mask edge, and the Pisces glyph at 11 o'clock is not clipped on the circle mask.

- [x] **STX-N023**: Native launch screen (Android, Android 12+, iOS)
  - _Must-have · kind:polish · depends on: STX-N018_
  - Files: `flutter_native_splash.yaml`, `android/app/src/main/res/values*/styles.xml`, `values-v31/styles.xml`, `values-night*/`, `drawable*/launch_background.xml`, `ios/Runner/Base.lproj/LaunchScreen.storyboard`
  - Acceptance criteria:
    - `flutter_native_splash.yaml`:
      - use `color: "#070A17"` / `color_dark: "#070A17"` instead of `background_image*`;
      - `image` / `image_dark: assets/brand/splash_wheel.png`;
      - `android_12`: `color "#070A17"`, `image assets/brand/splash_android12.png`, and no `icon_background_color`, so the wheel sits directly on the night background.
      - Keep `fullscreen: true` and `android_gravity` / `ios_content_mode: center`.
    - Regenerated with `fvm dart run flutter_native_splash:create`, then the manual overrides from commit 1c61c3a are updated, **not dropped**:
      - every `NormalTheme` `android:windowBackground` in `values/` and `values-night/` styles (and `-v31`) becomes `#070A17`, via a `@color/night_background` resource instead of `@android:color/black`;
      - the `LaunchScreen.storyboard` view `backgroundColor` becomes `red="0.027" green="0.039" blue="0.090"`. The tool writes white here; it must be fixed by hand after each regeneration, and the yaml header comment is updated to say so.
    - The wheel is the same size and position in the native splash and in the first Flutter frame (N024), so the hand-off does not jump. Measure on a 390×844 pt iPhone and a 411 dp Android phone; tune `splash_wheel.png` padding if needed.
    - No white or black flash on cold start: check both platforms, light and dark system theme, with a release build.

- [x] **STX-N024**: In-app splash (wordmark, tagline, pulse) and hand-off
  - _Should-have · kind:feature · depends on: STX-N016, STX-N023_
  - Design: `09_splash.png`
  - Files: `lib/app/app_root.dart` (or a new `lib/app/splash/starnyx_splash.dart`), the zodiac wheel painter from STX-N016
  - Acceptance criteria:
    - The first Flutter frame shows, on `#070A17`:
      - a soft radial glow behind the wheel: 640 px, gold @ 10 % fading to transparent, about 60 px above center;
      - the **zodiac wheel at 260 px**, reusing the N016 `CustomPainter` (no PNG);
      - 24 px below it, "StarNyx" in Space Grotesk 32/700, -0.8 tracking;
      - 8 px below that, the tagline "Mỗi ngày, một ngôi sao sáng lên." at 14 px `textSecondary`;
      - a footer 48 px above the bottom safe area: "OFFLINE · RIÊNG TƯ · KHÔNG TÀI KHOẢN" at 12/600, +1 tracking, `textTertiary`.
    - Pulse: a gold glow behind the wheel breathes 0 → 18 px → 0 over 2.4 s, ease-in-out. With reduced motion it is static. The wordmark and tagline fade in over 200 ms so the native → Flutter hand-off reads as one screen.
    - The splash stays up only while startup work runs (DB open, settings, onboarding flag from STX-U024, notification init), with **min 600 ms and max 2 s**. It never blocks on a slow step: after 2 s it routes on and the work continues.
    - It routes to onboarding or Habits exactly as today; the transition is a 250 ms cross-fade.
    - Strings localized (vi/en/ja); the footer uses existing privacy wording if it exists.
    - Widget test: the splash renders; after startup completes it routes to the right destination (fresh install → onboarding, existing data → Habits); it uses no infinite animation in tests (`pumpAndSettle` safe with reduced motion).

- [x] **STX-N025**: Notification small icon and accent
  - _Should-have · kind:polish · depends on: STX-N018_
  - Files: `android/app/src/main/res/drawable/ic_stat_starnyx.xml`, `lib/core/services/local_notification_service.dart`
  - Acceptance criteria:
    - `ic_stat_starnyx.xml` is redrawn as a 24 dp vector of the **simplified mark**: a ring (2 dp stroke), a dot at 12 o'clock and the sparkle, white, no glyphs. The resource name stays the same, so `_smallIcon` is unchanged.
    - The notification `color` stays `AppColors.primary`, which becomes `#F4C46A` after STX-N001. Check that Android tints the icon gold in the shade.
    - Checked on Android 13+ (light and dark shade) and on the status bar at 24 dp; screenshot goes in the PR.
    - iOS is unaffected (it uses the app icon).

## Epic N-L - Quality

- [x] **STX-N019**: Localize all new strings (vi / en / ja)
  - _Must-have · kind:polish · depends on: STX-N004 … STX-N017_
  - Acceptance criteria:
    - New keys:
      - `starnyx_form.zodiac.*` (12 names);
      - `starnyx_form.color_gold|lavender|ice|rose`;
      - `starnyx_form.symbol_current` ("Hiện tại");
      - `home.sign_and_lit`;
      - `nav.sky` ("Bầu trời");
      - `habits.title` → "Chòm sao của bạn";
      - `journal.compose_hint`;
      - `settings.privacy_title` / `settings.privacy_body`;
      - `settings.storage_summary`;
      - `onboarding.welcome.*` (new copy);
      - the template copy updates from N017.
    - Removed: `starnyx_form.symbol_category_*` and unused Obsidian-era keys.
    - vi, en and ja have identical key sets (existing key-parity test passes).
    - ja zodiac names: 牡羊座 牡牛座 双子座 蟹座 獅子座 乙女座 天秤座 蠍座 射手座 山羊座 水瓶座 魚座.

- [x] **STX-N020**: Visual QA against `docs/designs`
  - _Must-have · kind:test · depends on: STX-N006 … STX-N017, STX-N022 … STX-N025_
  - Acceptance criteria:
    - Each of the 18 screenshots in `docs/designs/` is compared side-by-side with the app at 390×844. Each screen is also checked at 320×568 and at text scale 2.0.
    - Differences are fixed or listed in the PR with a reason (e.g. a kept feature the mockup omits).
    - PR screenshots: Home (today not lit / lit / past day selected), Habit list (normal / reorder), Overview (week / month / year), Journal list, Journal editor, Journal detail, Form (create / edit with legacy symbol), Settings, Backup, About, Onboarding ×4, splash (native → Flutter hand-off), launcher icon on Android masks + iOS.
    - No overflow, no clipped text, nothing hidden behind the floating nav, no dead buttons.
    - **Done (2026-12-11).** Harness: `VISUAL=1 fvm flutter test test/visual/screens_visual_test.dart` writes PNGs for 390x844 and 320x568 (the app ignores system text scale, STX-F012) to `build/visual/` (override with `VISUAL_OUT`); skipped otherwise. Fixed: page-header trailing action floating mid-row; Overview range control truncated to "T..."; nav active slot hugging its label; duplicate sheet drag handle; language tile flag size and see-through shadow; journal date column ("THG 12", 2-digit day); editor sleep/keyword row; About wheel size; backup/About footnote weight; section label inset; Home/Overview/Journal/Settings header to first block = `AppSpacing.headerToContent` (F010).
    - **Accepted differences:** Inter renders ~5% wider than the mockup (browser font), so some lines wrap one word earlier; hugeicons glyphs (sparkles, gear, chart) instead of the mockup's hand-drawn ones; profile button shows a person icon, not an initial (no name stored); per-row edit pencil in the habit list and "Khôi phục dữ liệu" on the welcome page (kept features); no "Không theo dõi" chip (deliberately absent, tested); create form keeps the back chevron (pushed route) where the mockup shows ×; nav bottom is max(24 px, system inset) — matches the design on a 34 px home indicator and still clears Android button bars; Backup/About titles stay 32 px (mockup 30/28); sheet Cancel buttons use the dark variant; welcome title scrolls under the CTA at 320x568. Not rendered: native splash, launcher icon, blurred glows/shadows (the test engine ignores blur), CJK glyphs.

- [x] **STX-N021**: Tests and dead-code cleanup
  - _Must-have · kind:test · depends on: STX-N001 … STX-N019_
  - Acceptance criteria:
    - `fvm flutter analyze` clean; `fvm flutter test` passes. Widget tests use `rootBundle.clear()` for EasyLocalization, per the existing test setup.
    - Tests added or updated for:
      - zodiac catalog (N004);
      - legacy symbol in the form (N014);
      - grid cell states incl. leap year and 21 columns (N008);
      - nav semantics (N006);
      - CTA states (N009).
    - Removed:
      - Obsidian Lumina tokens, JetBrains Mono / Plus Jakarta Sans assets;
      - `HabitSymbols.groups` and the category chips;
      - the standalone `SelectedDateBar` pill if fully folded into N009;
      - month-label code in the grid, if any;
      - widgets left unused.
    - `dart format` applied; the R- and U-sections of this file are untouched.

---

# StarNyx Nocturne: QA Feedback (2026-12-11)

Feedback from testing the Nocturne build on a device. IDs `STX-F0xx`. Each issue names the root cause found in the code, so the fix goes where all callers route through. Design reference stays `docs/designs/` and the canvas.

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** F005 → F007 → F006 → F011 → F001 → F002 → F003 → F004 → F010 → F008 → F009. Do the bugs first, then the polish; F010 before the motion work so the screenshots are compared on final spacing.

## Epic F-A - Onboarding

- [x] **STX-F001**: Welcome (step 1): remove the "Không theo dõi" chip
  - _Must-have · kind:polish · depends on: —_
  - Files: `lib/features/onboarding/presentation/pages/onboarding_welcome_page.dart` (chip list at ~L104), `assets/translations/{vi,en,ja}.json`
  - Acceptance criteria:
    - The welcome page shows only two chips: "Hoàn toàn offline" and "Không tài khoản". They sit on one row at 390 px and wrap cleanly at 320 px.
    - The key `onboarding.welcome.chip_no_tracking` is removed from vi/en/ja (key-parity test stays green) unless it is still used elsewhere. Check with `grep` first.
    - Update `docs/designs/08_onboarding_welcome.png` expectations in STX-N016 / N020 (two chips).

- [x] **STX-F002**: Steps 2–3 header: drop the back button, right-align "Bỏ qua" like step 1
  - _Must-have · kind:polish · depends on: —_
  - Files: `lib/features/onboarding/presentation/widgets/onboarding_widgets.dart` (`OnboardingHeader`), `onboarding_template_picker_page.dart`, `onboarding_reminder_page.dart`, `onboarding_flow.dart`
  - Root cause:
    - "Bỏ qua" is not right-aligned because `OnboardingHeader` lays out `Expanded(step)` + `Flexible(TextButton)`. With flex 1:1 the `Flexible` gets half the row, and the button sits at the start of that half.
  - Acceptance criteria:
    - `OnboardingHeader` matches the welcome page header (step 1): the step label ("BƯỚC 2 / 3") on the left, "Bỏ qua" / the reminder skip label **flush right**. Same 44 px height, same `AppSpacing.pageHorizontal` / `pageTop` padding as step 1.
      - Implementation: `Expanded(step)` + an un-flexed `TextButton` whose label is bounded with `maxLines: 1` and `ConstrainedBox(maxWidth: ~45 % of the row)`. Or `Row(mainAxisAlignment: spaceBetween)`.
    - The `AppCircleIconButton` back button (`Key('onboarding-back')`) is **removed** from the header, along with its `onBack` parameter if nothing else needs it.
    - Going back still works everywhere:
      - iOS edge swipe (the nested `Navigator` uses `MaterialPageRoute`, which gives the Cupertino swipe on iOS; verify it is not blocked);
      - Android system/predictive back (handled by `NavigatorPopHandler` in `onboarding_flow.dart`).
    - While habits are being saved (`_saving` on the reminder page), back and swipe stay blocked (`PopScope(canPop: !_saving)`, unchanged).
    - Tests: the `onboarding-back` finders are removed or replaced by `tester.pageBack()` / a simulated system back. Add a widget test that "Bỏ qua" is right-aligned (its right edge ≈ screen width − `pageHorizontal`) on steps 1, 2 and 3.

- [x] **STX-F003**: Reminder step (3): skip alignment, footer icon, tap the time to open the Cupertino picker
  - _Must-have · kind:feature · depends on: STX-F002_
  - Files: `onboarding_reminder_page.dart` (footer ~L218–250; shared time card ~L395–470), `starnyx_form/presentation/widgets/starnyx_cupertino_picker.dart`
  - Acceptance criteria:
    - "Bỏ qua nhắc nhở" is right-aligned. This comes from F002; verify it here since this label is the longest, ellipsized only if it truly cannot fit.
    - The footer line under the "Bắt đầu" button loses its leading `strokeRoundedSlidersHorizontal` icon: centered text only (`onboarding.reminder.footer`, `labelSmall`, `textTertiary`).
    - The big shared time (`Key('onboarding-shared-time')`) becomes tappable. Tapping it opens `showStarnyxCupertinoDateTimePicker(mode: time)` with the current shared time, the same picker the per-habit rows already use via `_pickTime`.
      - Confirming sets the shared time.
      - Cancelling changes nothing.
      - The ↓ / ↑ buttons stay as quick ±step adjusters.
    - The time is wrapped in a real button: `Semantics(button: true, label: 'onboarding.reminder.edit_time')`, ≥ 44 px tall, with an ink/press state. It gets a subtle affordance: a 1 px dashed gold underline, or a small chevron-down after the time; pick one and match `06_habit_form.png` row style.
    - Picker minute interval matches the stepper step (or 1 min if the stepper uses 1). The picked value round-trips through `_parse`/format without drift.
    - Widget tests: tapping the shared time opens the picker; picking 21:30 updates the label; the per-habit row still opens its own picker.

- [x] **STX-F004**: Completion page: pin the "Vào màn hình chính" button to the bottom
  - _Must-have · kind:polish · depends on: —_
  - Files: `lib/features/onboarding/presentation/pages/onboarding_complete_page.dart` (CTA at ~L112 currently inside the `ListView` at ~L45)
  - Acceptance criteria:
    - The page is `Column(Expanded(scrollable content), bottom CTA area)`, the same structure as the reminder page footer.
      - The CTA stays fixed above the bottom safe area: padding `AppSpacing.sm` top, `pageHorizontal` sides, `sm` + safe-area bottom.
      - The habit rows and hero scroll behind it.
    - When content is short, the CTA is still at the bottom, not floating under the list.
    - When content is long (5 habits, 320×568, text scale 2.0), the list scrolls and nothing is hidden behind the button. Add an 8 px gap or a 24 px top fade on the CTA area.
    - Widget test: on a 320×568 surface with 5 habits, the CTA's bottom equals screen height − safe area − padding, and the last habit row is reachable by scrolling.

## Epic F-B - Settings

- [x] **STX-F005**: "Xóa toàn bộ dữ liệu ứng dụng" opens the backup screen instead of deleting
  - _Must-have · kind:bug · depends on: —_
  - Files: `lib/features/settings/presentation/pages/settings_page.dart` (~L127), `lib/features/settings/presentation/pages/backup_page.dart` (danger zone ~L154–200, confirm dialogs ~L240–260, success/error ~L85–100)
  - Root cause:
    - `onDeleteAllTap` pushes `BackupPage(onBack: …, showDangerZone: false)`, so it opens the backup screen with the delete section **hidden**. The delete flow only exists inside `BackupPage`'s danger zone.
  - Acceptance criteria:
    - Tapping "Xóa toàn bộ dữ liệu" in Settings runs the delete flow **in place**: the existing double confirm (`delete_all_confirm_*` then `delete_all_final_*`, destructive style) → `DeleteAllDataUseCase` → the success snackbar `delete_all_success`, or the error snackbar `delete_all_error`. There is no navigation to the backup page.
    - Extract the flow from `BackupPage` into one shared function, e.g. `Future<bool> confirmAndDeleteAllData(BuildContext)` in `settings/presentation/`. Remove the danger zone and the `showDangerZone` flag from `BackupPage`: per `15_backup.png` the backup page has no delete section, and Settings is the single entry point.
    - After a successful delete, the same side effects as today:
      - `onDataReplaced` fires (habits/journal/overview reload);
      - the onboarding flag resets (STX-U024), so the app returns to onboarding;
      - reminders are cleared.
    - Tests:
      - tapping the Settings row shows the first confirm dialog, and no `BackupPage` is pushed;
      - cancel at either step deletes nothing;
      - confirming both steps calls the use case once and triggers `onDataReplaced`.

- [x] **STX-F006**: Storage row in Settings wraps; it needs room for the full text
  - _Must-have · kind:bug · depends on: —_
  - Files: `settings_page.dart` (storage row ~L590–630)
  - Root cause:
    - The title (`Flexible`) and the summary (`Expanded`, `bodyLarge` 16 px, `textAlign.end`) share one row. "4 thói quen · 812 sao · 46 ghi chép" (≈ 260 px at 16 px) plus "Dung lượng" do not fit in the 318 px card content width, so the summary drops to a second line mid-phrase. en/ja and large numbers are worse.
  - Acceptance criteria:
    - Layout becomes two lines, both full width:
      - line 1 is the title "Dung lượng" at 13 px `textSecondary`;
      - line 2 is the summary at 15 px `textPrimary` with tabular figures and `softWrap: true`;
      - then the 6 px bar, 10 px below.
      - If a phrase must wrap (2.0 text scale), it wraps at the `·` separators, never inside "812 sao": use non-breaking spaces (` `) between number and unit.
    - No overflow and no clipped text at 320 px width, 2.0 text scale, in vi / en / ja, with large values (9 999 sao, 999 ghi chép).
    - Widget test at 320×568 and text scale 2.0: no `RenderFlex` overflow; the summary is fully visible.

- [x] **STX-F007**: Storage analysis shows raw placeholders `{habits} thói quen {checkins} sao {journal} ghi chép`
  - _Must-have · kind:bug · depends on: —_
  - Files: `backup_page.dart` (`_StorageSummaryRow`, ~L675), all `assets/translations/*.json`
  - Root cause:
    - `settings.storage_summary` uses **named** placeholders (`{habits}`, `{checkins}`, `{journal}`).
    - `backup_page.dart` passes **positional** `args: ['$habits', '$checkins', '$journal']`. easy_localization only replaces `{}` with positional args, so the braces are printed as-is.
    - `settings_page.dart` already passes `namedArgs` correctly, which is why only one screen shows it.
  - Acceptance criteria:
    - `_StorageSummaryRow` uses `namedArgs: {'habits': …, 'checkins': …, 'journal': …}`. Better: both call sites use one helper, `storageSummaryText(StorageStats)`, so they cannot drift again.
    - Audit for the same mistake across the app:
      - grep every `.tr(args:` and `.plural(` call;
      - check that its translation uses `{}`, not `{name}`;
      - and the reverse: `namedArgs` with a `{}` string.
      Fix every mismatch found and list them in the PR.
    - Add a guard test that loads `vi.json` and fails if any key mixes `{}` and `{name}`. Optionally, a test that pumps Settings and Backup and asserts no `Text` contains `{` or `}`.
    - Values shown match `StorageStats` (habit count, completion count, journal count), with plural forms correct in en ("1 habit · 1 star · 1 note").

## Epic F-C - Navigation & Motion

- [x] **STX-F008**: Bottom nav: animated sliding pill and tab-switch transition
  - _Must-have · kind:feature · depends on: STX-N006_
  - Files: `lib/app/shell/app_shell.dart` (`AppShellBottomNavBar`, `_AppShellNavDestination` ~L230–345, `IndexedStack` ~L197), `lib/core/constants/app_durations.dart`
  - Current:
    - Each destination animates only its own width (`AnimatedSize`), so the gold pill jumps between tabs and the content swaps instantly.
  - Acceptance criteria:
    - **Sliding pill:**
      - One gold-soft pill is painted **behind** the destinations. It animates its `left` + `width` from the old tab to the new one. Measure the slots with `GlobalKey`/`LayoutBuilder`, or use a fixed-width layout where the active slot is wider. ~280 ms, `Curves.easeOutCubic`.
      - The 20×2 glow indicator rides with the pill.
      - The label fades/slides in inside the new slot (≈ 120 ms delay, 160 ms fade); the old label fades out.
      - Icon color tweens `textTertiary` ↔ gold.
      - Light `HapticFeedback.selectionClick()` on change.
    - **Tab content transition** (keep `IndexedStack` state: scroll offsets, blocs):
      - a fade-through: the outgoing tab fades out over 90 ms; the incoming tab fades in and scales 0.98 → 1.0 over 210 ms;
      - only the two tabs involved are animated; the others are `Offstage` + `TickerMode(enabled: false)`;
      - re-tapping the active tab does nothing, or scrolls it to the top, as today.
    - Reduced motion (`MediaQuery.disableAnimations`): no slide, no scale, instant switch.
    - Fast double taps across 3 tabs never leave two tabs visible or the pill mid-way. The animation retargets from its current value.
    - Works at 320 px and 2.0 text scale (the label may ellipsize, the pill never overflows the bar).
    - Widget tests:
      - after tapping Overview and pumping 300 ms, the pill rect equals the Overview slot;
      - with `disableAnimations` the switch is complete after one frame;
      - tab state is preserved (scroll offset kept after switching away and back).

- [x] **STX-F009**: Shared page transition for the whole app
  - _Must-have · kind:feature · depends on: —_
  - Files: `lib/app/theme/app_theme.dart` (`pageTransitionsTheme`), every `MaterialPageRoute` / `showModalBottomSheet` / dialog call (11 `MaterialPageRoute` today), `onboarding_flow.dart`, splash hand-off (`STX-N024`)
  - Acceptance criteria:
    - `AppTheme.dark()` sets one `PageTransitionsTheme`:
      - iOS: `CupertinoPageTransitionsBuilder` (keeps the edge-swipe back);
      - Android: `PredictiveBackPageTransitionsBuilder`, which supports Android 14+ predictive back and otherwise falls back to the default forward transition. Verify the builder exists in Flutter 3.47.8 via Context7/docs before coding; else use `FadeForwardsPageTransitionsBuilder` / `ZoomPageTransitionsBuilder` and document it.
      - The page background during the transition is `#070A17`, so no white/black flash between pages.
    - All pushes go through `MaterialPageRoute` (or a single `AppRoute` helper) so the theme applies. There are no ad-hoc `PageRouteBuilder`s with their own curves, except the splash → app cross-fade (250 ms) and full-screen editors that intentionally slide up: journal editor and habit form use a bottom-to-top `fullscreenDialog` transition, documented.
    - Sheets (backup, language, pickers) share one motion: 300 ms `easeOutCubic` in, 200 ms `easeInCubic` out, 60 % scrim fade. Dialogs: 180 ms fade + scale 0.96 → 1.
    - Durations live in `AppDurations` (`short 150`, `medium 250–300`, `long 400`); no magic numbers in widgets.
    - Reduced motion: transitions become instant fades of ≤ 100 ms (or none).
    - Manual check on iOS + Android: Settings → Backup → back, Home → Habit list → back, Journal → detail → editor → back, onboarding steps 1→2→3→back. Record a short screen video and attach it to the PR.

## Epic F-D - Layout consistency

- [x] **STX-F010**: One spacing system for every screen
  - _Must-have · kind:polish · depends on: —_
  - Files: `lib/core/constants/app_spacing.dart` (`pageHorizontal = 20`, `pageTop = 12`), every page under `lib/features/**/pages/`, `lib/core/widgets/*`
  - Current outliers found (not exhaustive; the PR must grep all `EdgeInsets` literals):
    - `journal_page.dart:576` `fromLTRB(16, 14, 16, 14)`;
    - `habit_list_page.dart:353` `fromLTRB(16, 14, 8, 14)`;
    - `onboarding_template_picker_page.dart:212` `fromLTRB(16, 14, 16, 14)`;
    - `overview_page.dart:182` `all(18)`;
    - `onboarding_welcome_page.dart:72` `symmetric(horizontal: 24)`;
    - `journal_editor_page.dart:242` `symmetric(horizontal: 20)`;
    - `app_shell.dart:256` `fromLTRB(16, 0, 16, 24)` (nav inset, legitimate but should be a token);
    - mixed `AppSpacing.md/lg/sm` page paddings across screens.
  - Acceptance criteria:
    - Spacing contract, added to `AppSpacing` / a new `AppInsets` and documented in its doc comment:

      | Token | Value | Use |
      |-------|-------|-----|
      | `page` | horizontal **20** on every screen (tabs, sub-pages, onboarding, sheets) | Onboarding 24 → 20. |
      | `pageTop` | **12** below the safe area | Then the 44 px header row. |
      | `headerToContent` | **16** | Title/header → first block. |
      | `section` | **24** | Gap between sections (overline + group). |
      | `stack` | **12** | Gap between cards in a list. |
      | `tight` | **8** | Gap between chips / tiles. |
      | `card` | **16** all sides | Standard cards and rows. Hero cards (ring, grid, export/import) use `cardHero` **18**; list-row cards use `cardRow` `14 × 16` (v × h). |
      | `navInset` | 16 sides / 24 bottom (floating nav) | |
      | `navClearance` | 24 + 68 + 12 + safe area | Bottom padding of tab pages. |
      | `sheet` | `10 20 34` | Sheets. |
      | `ctaBottom` | **24** + safe area | Pinned CTA area on non-tab pages. |

    - Every page and shared widget uses these tokens. `grep -rn "EdgeInsets\.\(all\|symmetric\|fromLTRB\|only\)([0-9]" lib/` returns 0 hits outside `app_spacing.dart`; component-internal paddings (icon button 0, chip 14) are named constants in the widget.
    - Header rows are aligned: page title / back button / overline start at x = 20 on every screen, and the first card's top edge is at the same y on all four tabs (header → content = 16).
    - The visual QA (STX-N020) is redone for padding only. Overlay screenshots of Home / Overview / Journal / Settings / Habit list / Backup / About / Onboarding ×4 at 390 px against a 20 px guide, attached to the PR.
    - No overflow at 320 px / 2.0 scale after the change.

## Epic F-E - Journal

- [x] **STX-F011**: Journal detail: the title is not centered
  - _Must-have · kind:bug · depends on: —_
  - Files: `lib/core/widgets/app_page_header.dart` (`centerTitle` branch ~L54), `journal_detail_page.dart` (~L120–150); also check `journal_editor_page.dart` and `starnyx_form_page.dart`, which use `centerTitle: true`
  - Root cause:
    - `AppPageHeader(centerTitle: true)` builds `Row(back, Expanded(title, textAlign: center), trailing)`, so the title is centered in the space *between* the slots, not on the screen. On the detail page the left slot is one 44 px button and the right slot is two (edit + delete ≈ 96 px), so the title is pushed left.
    - The page also pads the header asymmetrically: `fromLTRB(xxs, xxs, pageHorizontal, xxs)`.
  - Acceptance criteria:
    - Fix it once in `AppPageHeader`: the centered title is laid out against the **full row width**, using `NavigationToolbar(centerMiddle: true)` or a `Stack` with the title `Center`ed and the leading/trailing slots on top. Its max width is `rowWidth − 2 × max(leadingWidth, trailingWidth)` so it never runs under the buttons; ellipsize past that.
    - All `centerTitle` users (journal detail, journal editor, habit form) get symmetric outer padding `AppSpacing.page` (F010). The title's center x equals the screen center ±1 px.
    - Widget test for `AppPageHeader`: with 1 leading and 2 trailing buttons, `tester.getCenter(title).dx == screenWidth / 2`. Same for 1/1 and 1/0.

- [x] **STX-F012**: Fixed font size for the whole app (ignore the OS font settings)
  - _Must-have · kind:feature · depends on: —_
  - User feedback: "cố định font chữ cho toàn app, không cho chỉnh font theo hệ thống máy".
  - Font families are already bundled (Space Grotesk, Inter in `pubspec.yaml`), so the system font is never used. The remaining OS influence is the font size (text scale) and iOS/Android bold text.
  - Done: `MaterialApp.builder: fixedTextBuilder` in `lib/app/app.dart` overrides `MediaQuery` with `textScaler: TextScaler.noScaling` and `boldText: false`.
  - Test: `test/app/fixed_text_builder_test.dart` sets the platform text scale to 2.0 and expects `TextScaler.noScaling`.
  - Trade-off: users with large system text get the design size. Overflow checks at text scale 2.0 in other issues no longer apply; 320×568 at scale 1.0 still does.

- [x] **STX-F013**: The app accent follows the active habit's color
  - _Must-have · kind:feature · depends on: —_
  - User feedback: "bottom app bar có thể đổi màu theo màu của chòm sao đang chọn" → "màu mặc định toàn app sẽ thay đổi theo màu của chòm sao đang chọn luôn".
  - Done:
    - `ActiveStarnyxColorCache.color` is a `ValueNotifier`; Home saves the active habit's color and clears it when no habit is left (gold again).
    - `StarNyxApp` rebuilds `AppTheme.dark(accent:)` on change, so `colorScheme.primary`, switches, progress, the nav pill/label and every `context.accent` / `context.accentSoft` (extension in `app_colors.dart`) take the habit color.
    - Screens use `context.accent` instead of `AppColors.primary` (journal, overview ring + heatmap, settings, backup sheets, language sheet, habit list, shared widgets).
  - Kept gold on purpose (brand): splash, zodiac wheel (onboarding/About/splash), notification icon, journal mood colors, onboarding (no habit yet).
  - Tests: `app_shell_test.dart` (nav takes the theme accent; cache notifies on save/clear). Visual harness renders with the accent.

- [x] **STX-F014**: Rename the app to Zodia
  - _Must-have · kind:chore · depends on: —_
  - User decision: the app is called **Zodia** (zodiac theme); StarNyx no longer fits.
  - Done: `app.title` and every user-facing "StarNyx" in vi/en/ja (habit-level errors now say "habit"/"thói quen"/"習慣"); iOS `CFBundleDisplayName`/`CFBundleName`; Android `android:label`; notification channel name; language-sheet preview; export file prefix `zodia_backup_` (old `starnyx_backup_` temp files still cleaned up); README title; brand SVG aria-labels.
  - Kept on purpose: Dart package `starnyx`, bundle id / application id, class names, the backup format `starnyx-backup` and extension `.starnyxbak` (old backups keep importing), drift schema.

- [x] **STX-F015**: Full rename in code: package `zodia`, entity `Habit`
  - _Must-have · kind:chore · depends on: STX-F014_
  - User decision: the app ships next year, so old data does not need to survive; rename everything, class names included.
  - Done:
    - Dart package `starnyx` → `zodia` (all imports); `StarNyxApp` → `ZodiaApp`, `StarnyxSplash` → `ZodiaSplash`.
    - Entity `StarNyx` → `Habit` everywhere (`HabitRepository`, `habitId`, `lib/features/habit_form/`, use cases, tests, translation group `habit_form`).
    - Bundle id / applicationId / Android namespace → `com.longnm.zodia` (Kotlin dir moved).
    - Fresh database `zodia.sqlite`, table `habits`, column `habit_id`, schema version reset to 1 (old migrations and their test removed).
    - Backup format `zodia-backup`, extension `.zodiabak`, export prefix `zodia_backup_`; SharedPreferences keys renamed.
    - Brand files `zodia_wheel.svg`, `zodia_mark_mono.svg`, notification icon `ic_stat_zodia`; Makefile, brand README, LICENSE, VS Code launch names.
    - Android: core library desugaring enabled (flutter_local_notifications 21 requires it; the debug APK did not build before).
  - Kept: `docs/` history (issue texts, spec file names), the `STX-` issue ids, the repo folder name.
  - Checks: analyze clean, 350 tests, `flutter build apk --debug` and `flutter build ios --debug --no-codesign` both succeed.
  - After pulling: run `make gen` (drift code is regenerated), uninstall the old app from test devices (new bundle id = a second app), and on iOS let Xcode create the provisioning profile for `com.longnm.zodia`.
