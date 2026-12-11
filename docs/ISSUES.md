# Zodia Redesign: Issues

Redesign from fixed stars to user-chosen Hugeicons symbols ("Night Lights" concept).
Hugeicons **Free** package (`stroke-rounded` style only).

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** R001 → R003 → R004 → R005 → (R006, R007) → (R008, R009) → R015. R012 and R013 can run in parallel from the start.


## Epic R-A - Icon Foundation

- [x] **STX-R001**: Add hugeicons and an AppIcon widget to replace AppSvgIcon
- [x] **STX-R002**: Migrate all UI icons to Hugeicons and delete unused SVG assets
- [x] **STX-R003**: Curate the habit symbol catalog (habit_symbols.dart)

## Epic R-B - Data

- [x] **STX-R004**: Add icon column to zodia (schema v3 → v4)
- [x] **STX-R005**: Support optional icon field in backup export/import

## Epic R-C - Form

- [x] **STX-R006**: Symbol picker and 7-day preview in create/edit form

## Epic R-D - Home

- [x] **STX-R007**: Render habit symbol and new day states in the year grid
- [x] **STX-R008**: Replace firework with bloom animation and add haptics
- [x] **STX-R009**: Make the check-in action explicit (Light today / Lit)
- [x] **STX-R010**: Show symbol in header plus longest streak and yearly rate
- [x] **STX-R011**: Show habit symbol in the switcher sheet rows

## Epic R-E - Copy & Visuals

- [x] **STX-R012**: Rewrite vi/en/ja copy for the Night Lights voice
- [x] **STX-R013**: Localize the reminder notification body
- [x] **STX-R014**: Replace star-specific decorative visuals

## Epic R-F - Quality

- [x] **STX-R015**: Tests for migration, backups, grid states and symbol picker

## Epic R-G - Post-MVP

- [x] **STX-R016**: Per-symbol light-up animations
- [x] **STX-R017**: Quiet milestones at 7 / 30 / 100 days
- [x] **STX-R018**: Shareable 'Your year' image
- [x] **STX-R019**: Spec: weekly targets (e.g. 3× per week)

---

# Zodia UI Redesign: Issues (Obsidian Lumina)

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

## Epic U-A - Design System Foundation

- [x] **STX-U001**: Bundle Space Grotesk, Plus Jakarta Sans and JetBrains Mono
- [x] **STX-U002**: Replace AppColors with the Obsidian Lumina palette
- [x] **STX-U003**: Rebuild AppTheme typography and component themes
- [x] **STX-U004**: Restyle shared widgets to Obsidian Lumina
- [x] **STX-U005**: Remove cosmic/starfield remnants and dead assets

## Epic U-B - Navigation Shell

- [x] **STX-U006**: Introduce 4-tab bottom navigation (Habits / Overview / Journal / Settings)

## Epic U-C - Habits Tab (Home)

- [x] **STX-U007**: Restyle the Habits (home) screen to `trang_chu`
- [x] **STX-U008**: Habit list / switcher screen (`quan_ly_thoi_quen`)

## Epic U-D - Overview Tab

- [x] **STX-U009**: Aggregate stats use case for Overview
- [x] **STX-U010**: Overview screen (`tong_quan_thong_ke`)

## Epic U-E - Journal Tab

- [x] **STX-U011**: Journal list screen (`nhat_ky`)
- [x] **STX-U012**: Journal detail screen (`chi_tiet_nhat_ky`)
- [x] **STX-U013**: Journal edit support
- [x] **STX-U014**: (Optional) Journal metadata — mood, energy, sleep, tags

## Epic U-F - Settings Tab

- [x] **STX-U015**: Settings screen (`cai_dat`)
- [x] **STX-U016**: Backup & export screen (`sao_luu_xuat_du_lieu`)
- [x] **STX-U017**: Delete-all-data use case

## Epic U-G - Form (Create / Edit Habit)

- [x] **STX-U018**: Restyle create/edit habit form (`them_thoi_quen` / `chinh_sua_thoi_quen`)
- [x] **STX-U019**: Delete-habit confirmation dialog (`xac_nhan_xoa_thoi_quen`)

## Epic U-H - Onboarding

- [x] **STX-U020**: Onboarding flow — welcome screen (`chao_mung`)
- [x] **STX-U021**: Onboarding flow — template picker (`chon_thoi_quen_mau`)
- [x] **STX-U022**: Onboarding flow — reminder setup (`thiet_lap_nhac_nho`)
- [x] **STX-U023**: Onboarding flow — completion screen (`hoan_tat_onboarding`)
- [x] **STX-U024**: Onboarding state, routing and first-run detection

## Epic U-I - Quality

- [x] **STX-U025**: Localize all new strings (vi / en / ja)
- [x] **STX-U026**: Visual QA pass against mockups
- [x] **STX-U027**: Tests and dead-code cleanup

---

# Zodia UI Redesign: Issues (Nocturne · Zodiac)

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

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** N001 → N002 → N003 → N004 → N005 → N006 → N007 → N008 → N009 → N014 → N010 → N011 → N012 → N013 → N015 → N016 → N017 → N026 → N027 → N028 → N018 → N022 → N023 → N024 → N025 → N019 → N020 → N021. N018 + N022 (icon) can start any time in parallel since they do not depend on the token work.

## Epic N-A - Design Tokens & Shared Widgets

- [x] **STX-N001**: Replace AppColors with the Nocturne palette
- [x] **STX-N002**: Typography: Space Grotesk headings + Inter body
- [x] **STX-N003**: Radii, sizes and shared widgets restyled to Nocturne

## Epic N-B - Zodiac Symbols

- [x] **STX-N004**: Zodiac symbol catalog (HabitSymbols)
- [x] **STX-N005**: Onboarding templates and defaults use zodiac signs and new presets

## Epic N-C - Navigation Shell

- [x] **STX-N006**: Floating pill bottom navigation

## Epic N-D - Home (Bầu trời)

- [x] **STX-N007**: Home header: habit pill, profile button, year header
- [x] **STX-N008**: Year grid: 21 columns, zodiac glyph per lit day, no month labels
- [x] **STX-N009**: Stats cards, check-in CTA and journal shortcut

## Epic N-E - Habit List

- [x] **STX-N010**: Habit list ("Chòm sao của bạn")

## Epic N-F - Overview

- [x] **STX-N011**: Overview: segmented range, ring card, discipline matrix, per-habit bars

## Epic N-G - Journal

- [x] **STX-N012**: Journal list
- [x] **STX-N013**: Journal editor and detail restyle

## Epic N-H - Habit Form

- [x] **STX-N014**: Create / edit habit form with zodiac picker

## Epic N-I - Settings

- [x] **STX-N015**: Settings, backup and about restyle

## Epic N-J - Onboarding

- [x] **STX-N016**: Onboarding welcome with zodiac wheel
- [x] **STX-N017**: Restyle onboarding template picker, reminder and complete pages

## Epic N-M - Empty States & Secondary Screens

- [x] **STX-N026**: Empty states for Home, Overview and Journal
- [x] **STX-N027**: About page, backup page and backup sheets
- [x] **STX-N028**: Language picker sheet with live preview

## Epic N-K - App Icon & Splash

- [x] **STX-N018**: Export brand assets (master SVG + PNG set)
- [x] **STX-N022**: Regenerate the launcher icon (iOS + Android adaptive + themed)
- [x] **STX-N023**: Native launch screen (Android, Android 12+, iOS)
- [x] **STX-N024**: In-app splash (wordmark, tagline, pulse) and hand-off
- [x] **STX-N025**: Notification small icon and accent

## Epic N-L - Quality

- [x] **STX-N019**: Localize all new strings (vi / en / ja)
- [x] **STX-N020**: Visual QA against `docs/designs`
- [x] **STX-N021**: Tests and dead-code cleanup

---

# Zodia Nocturne: QA Feedback (2026-12-11)

Feedback from testing the Nocturne build on a device. IDs `STX-F0xx`. Each issue names the root cause found in the code, so the fix goes where all callers route through. Design reference stays `docs/designs/` and the canvas.

Tick `[x]` when an issue is done.

**Rule:** when an issue is done, tick its `[x]` in this file and commit the change (issue work + this file) before moving on to the next issue.

**Suggested order:** F005 → F007 → F006 → F011 → F001 → F002 → F003 → F004 → F010 → F008 → F009. Do the bugs first, then the polish; F010 before the motion work so the screenshots are compared on final spacing.

## Epic F-A - Onboarding

- [x] **STX-F001**: Welcome (step 1): remove the "Không theo dõi" chip
- [x] **STX-F002**: Steps 2–3 header: drop the back button, right-align "Bỏ qua" like step 1
- [x] **STX-F003**: Reminder step (3): skip alignment, footer icon, tap the time to open the Cupertino picker
- [x] **STX-F004**: Completion page: pin the "Vào màn hình chính" button to the bottom

## Epic F-B - Settings

- [x] **STX-F005**: "Xóa toàn bộ dữ liệu ứng dụng" opens the backup screen instead of deleting
- [x] **STX-F006**: Storage row in Settings wraps; it needs room for the full text
- [x] **STX-F007**: Storage analysis shows raw placeholders `{habits} thói quen {checkins} sao {journal} ghi chép`

## Epic F-C - Navigation & Motion

- [x] **STX-F008**: Bottom nav: animated sliding pill and tab-switch transition
- [x] **STX-F009**: Shared page transition for the whole app

## Epic F-D - Layout consistency

- [x] **STX-F010**: One spacing system for every screen

## Epic F-E - Journal

- [x] **STX-F011**: Journal detail: the title is not centered
- [x] **STX-F012**: Fixed font size for the whole app (ignore the OS font settings)
- [x] **STX-F013**: The app accent follows the active habit's color
- [x] **STX-F014**: Rename the app to Zodia
- [x] **STX-F015**: Full rename in code: package `zodia`, entity `Habit`