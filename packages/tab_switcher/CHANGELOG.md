## Unreleased

- Opening a tab from the grid no longer slides the header in (the page controller restored a stale,
  out-of-range page, e.g. after closing tabs in the grid).
- Previews follow the screen density: `previewScale` (default .6 of the device pixel ratio) replaces
  the fixed `previewPixelRatio` (.5 logical, blurry on phones).
- Header swipes settle faster (`SnappyPageScrollPhysics`: stiffer spring, shorter flicks change the tab).
- `TabSwitcher.isActive(context)`: whether a tab's content is the one in front (for `PopScope`s in tabs).
- `TabSwitcher.isVisible(context)`: whether a tab's content is on screen (in front, or swiped in); for
  content that draws by itself, like platform views.
- Over the grid the header blends into the background (no tab colour, no hairline).
- The header has its own background (`headerColor`, default `surfaceContainer`) and a hairline under it.

## 2.0.0-dev.1

Rewrite for Dart 3 and Material 3 (developed inside the nux repository):

- `TabSwitcherController` is a `ChangeNotifier`: open, select, close (with confirmation for unsaved
  changes), undo close, pin, groups, close others, move.
- Live and parked tabs: the current tab and the most recently used ones stay mounted, so their state
  survives switching; older ones are unmounted and shown by a preview image.
- Header swipe switches tabs with the body following; swipe down opens the grid.
- Wide layouts get a tab strip.

## 1.0.1

- Last release of the original package.
