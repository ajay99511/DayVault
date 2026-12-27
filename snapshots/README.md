# Play Store graphics

Listing graphics for Google Play, rendered headlessly from the **real app UI**
(the actual screens, theme tokens and fonts) by
[`test/snapshots/play_store_snapshot_generator_test.dart`](../test/snapshots/play_store_snapshot_generator_test.dart).
No emulator or device is involved.

All files are 24-bit PNGs without an alpha channel, as Play Console requires.

| File | Size | Play Console slot | Feature shown | Headline |
|---|---|---|---|---|
| `00_feature_graphic_1024x500.png` | 1024 × 500 | Feature graphic | Logo lockup, capability badges, Journal + Identity previews | *Your private journal, your evolving self* |
| `01_journal_feed.png` | 1080 × 1920 | Phone screenshot 1 | Journal timeline, filters, "On this day" | *Your days, beautifully / kept in one place* |
| `02_entry_editor.png` | 1080 × 1920 | Phone screenshot 2 | Entry editor: Story/Event modes, mood, time, place | *Capture a moment / the way it felt* |
| `03_preference_drift.png` | 1080 × 1920 | Phone screenshot 3 | Identity rankings with covers, ratings, drift arrows | *Watch your tastes / evolve over time* |
| `04_calendar_recall.png` | 1080 × 1920 | Phone screenshot 4 | Calendar day sheet with that day's timeline | *Every day you lived, / one tap away* |
| `05_vision_board.png` | 1080 × 1920 | Phone screenshot 5 | Vision board grid, progress, achieved goals | *Picture the year / you're building* |
| `06_insights.png` | 1080 × 1920 | Phone screenshot 6 | Streak, mood, words, weekly consistency chart | *See your streaks / and patterns grow* |
| `07_private_by_design.png` | 1080 × 1920 | Phone screenshot 7 | PIN lock screen with biometric option | *Locked with your PIN, / kept on your device* |
| `08_dark_and_light.png` | 1080 × 1920 | Phone screenshot 8 | Dark and light themes side by side | *Dark or light, / designed for you* |
| `09_tablet_journal.png` | 1920 × 1200 | Tablet screenshot 1 (7" & 10") | Journal at tablet width | *Room to reflect / on bigger screens* |
| `10_tablet_identity.png` | 1920 × 1200 | Tablet screenshot 2 (7" & 10") | Identity rankings at tablet width, light theme | *Everything you love, / ranked your way* |

## Regenerating

```bash
touch snapshots/.regenerate          # PowerShell: New-Item snapshots/.regenerate
flutter test test/snapshots
rm snapshots/.regenerate
```

Or delete a single PNG and run `flutter test test/snapshots` to re-render only
that one. With every PNG present and no `.regenerate` file, the generator skips
itself, so the normal `flutter test` run stays fast. It never renders when
`CI=true`.

The first run downloads the fonts (about 0.6 MB: Outfit, Libre Baskerville and
Noto Emoji, all under the SIL Open Font License) into `.dart_tool/snapshot_fonts/`.
Each file is checked against a pinned SHA-256. Later runs work offline.

## What is real and what is synthetic

- **UI: real.** Every screen is the app's own widget, running against an
  in-memory store. The marketing frame, bezels and status bar are drawn around
  it. Nothing inside the device is mocked up.
- **Data: synthetic.** The data comes from the demo fixtures in `assets/mock/`,
  passed through `test/snapshots/support/synthetic_dataset.dart`:
  - real film, book and album titles become invented ones;
  - the most recent entries are moved onto consecutive days, so the streak,
    calendar and chart look active.

  The shipped fixtures themselves are not modified.
- **Images: procedural.** Every photo, cover and vision-board pin is painted by
  `test/snapshots/support/procedural_art.dart`. No stock photography or
  third-party artwork appears anywhere.
- **Emoji: monochrome.** The `flutter test` engine cannot paint colour emoji
  glyphs, so mood icons render as Noto Emoji line art rather than in colour as
  on a device.
- **Status bar: system demo mode.** 9:41, full signal, 100% battery and no
  notification icons.

## Layout notes

- Phones lay out at **412 × 892 dp** (19.5:9). On a shorter 412 × 824 dp
  screen the lock screen's column overflows by 4 dp. That is an app layout bug,
  and the reason a 1:2 phone is not used here.
- Tablets lay out at **960 × 600 dp**, above the app's 900 dp wide-layout
  breakpoint. The app has no two-pane or NavigationRail layout, so the tablet
  slides show the real centred, width-capped column instead of inventing one.
