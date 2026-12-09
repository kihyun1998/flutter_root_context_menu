## 0.12.0

- **feat**: Add optional `onClose` callback to `showRootContextMenu()` and `RootContextMenuController.showMenu()`. It runs once when that menu closes, by any path: `closeRootContextMenu()`, a pointer down outside the menu, an item tap, a route change seen by `ContextMenuRouteObserver`, or replacement by another menu. It runs after the menu is removed, and before a tapped item's `onTap`. Lets a caller forget its menu instead of checking `isRootContextMenuOpen()`, which reports any caller's menu (#16). An exception thrown by `onClose` is reported to `FlutterError.reportError` and not rethrown, so the close goes on: a tapped item's `onTap` still runs and a replacing menu is still shown. A close requested during a build, layout or paint, such as `ContextMenuRouteObserver` seeing a page removed from a `Navigator(pages:)`, waits until the frame ends, so `onClose` may call `setState`; until then `isRootContextMenuOpen()` returns true, and that close does nothing if the menu has already closed or been replaced. A call that replaces an open menu during a build, layout or paint waits until the frame ends as a whole, so the replaced menu's `onClose` runs after that call returns (#18). An `onClose` that opens a menu every time it runs makes replacing that menu loop without end, as the doc comment now states.
- **chore**: The pubspec lists its pub.dev topics under `topics:` (context-menu, menu, submenu, widget, animation). They were under `tags:`, which pub ignores, so no published version carried a topic.
- **example**: Control-panel switch labels wrap instead of overflowing the fixed-width panel. The example's widget test, still the `flutter create` counter template that never matched the app, now smoke-tests the playground: it builds and opens its context menu on a secondary click.
- **example**: The playground area and the second page scroll when their content does not fit, instead of overflowing (the playground in the narrow layout, window width 800 or less; the second page at heights below its content). A right-click anywhere in either one still opens the menu.
- **example**: The second page's "Close Menu (3s delay)" button closes only the menu the second page opened, which it tracks with `onClose`; a menu opened elsewhere within the 3 seconds, back on the playground say, stays open. Before, it called `closeRootContextMenu()` and closed whatever menu was open when the timer fired. Its "How to Test" steps now give the order that works: press the button, then right-click within 3 seconds, since pressing the button closes a menu that is already open.
- **example**: The playground's "Test Route Observer" button opens the second page 3 seconds after the press, and is disabled and labelled "Opening the second page in 3 seconds..." until then, so a menu opened in between is closed by `ContextMenuRouteObserver` when the page is pushed. Before, its hint said to open a menu and then press the button, but the press closed that menu as a click outside it before the page changed, so the observer never closed a menu in this demo. The hint now gives the order that works: press the button, then right-click within 3 seconds. The second page now says what the observer does instead of "ContextMenuRouteObserver is working!".

## 0.11.0

- **feat**: Add optional `useBarrier` parameter to `showRootContextMenu()` (default `false`). When enabled, hover, clicks and scrolling outside the open menu no longer reach the widgets behind it; a click outside still closes the menu but is consumed. Idea from #1 by @yuing798.
- **feat**: Add optional `barrierPassesSecondaryClick` parameter to `showRootContextMenu()` (default `false`). With `useBarrier`, lets a right-click outside the menu reach the widget below, so one right-click elsewhere closes the menu and opens the next one. Hover, primary clicks and scrolling stay blocked.
- **example**: Add Barrier and "Pass right-click" toggles to the playground control panel.

## 0.10.1

- **fix**: Add explicit `mouseCursor` to menu items — `SystemMouseCursors.click` for enabled items, `SystemMouseCursors.forbidden` for disabled. Required after Flutter updates where `GestureDetector` no longer implicitly switches the cursor on hover.

## 0.10.0

- **BREAKING**: Remove implicit `Opacity` wrappers on menu item icons and the default submenu chevron. Previously, disabled items dimmed the icon to `0.4` and the default chevron to `0.3`/`0.6`. Icons are now rendered as-is regardless of `enabled`. Policy: the library styles only what it renders (text, default chevron); user-provided widgets are rendered unchanged. If you want icons to reflect the disabled state, build the icon widget accordingly at call-site (e.g. `Icon(Icons.cut, color: Colors.grey)`).
- **feat**: Add `disabledTextStyle` to `ContextMenuConfig` for customizing the text style of disabled menu items. Replaces `textStyle` and ignores `ContextMenuItem.textColor` when set. Falls back to `textStyle.copyWith(color: Colors.grey)` when `null`.
- **example**: Add Disabled State section to the playground control panel and sample disabled items (standard + submenu) to the demo menu.

## 0.9.0

- **feat**: Add optional `title` parameter to `showRootContextMenu()` for displaying a header label at the top of the root menu (useful for distinguishing context menus from different sources)
- **feat**: Add `titleStyle` and `titlePadding` to `ContextMenuConfig` for customizing title appearance
- **example**: Add Menu Title section to the playground control panel (toggle + text field)

## 0.8.0

- **BREAKING**: Extract submenu options from `ContextMenuConfig` into new `SubmenuConfig` class
  - `submenuOpenDelay` → `submenu.openDelay`
  - `submenuCloseDelay` → `submenu.closeDelay`
  - `submenuHorizontalOffset` → `submenu.horizontalOffset`
  - `submenuAnimationBuilder` → `submenu.animationBuilder`
  - `submenuAnimationDuration` → `submenu.animationDuration`
  - `maxSubmenuDepth` → `submenu.maxDepth`
- **feat**: Add `SubmenuConfig.icon` for customizing the submenu trailing icon (default: `Icons.chevron_right`)
- **feat**: Add `SubmenuConfig.copyWith()` for ergonomic single-field updates
- **fix**: Custom submenu icon no longer has forced `Opacity` wrapper — rendered as-is for full styling control

## 0.7.0

- **feat**: Add `ContextMenuItem.submenu()` for nested submenu support with unlimited depth
- **feat**: Submenus open on hover (desktop) and tap (touch) with configurable delays
- **feat**: Smart submenu positioning with automatic left/right flip on screen edge overflow
- **feat**: Add `submenuOpenDelay`, `submenuCloseDelay`, `submenuHorizontalOffset` config options
- **feat**: Add `submenuAnimationBuilder` and `submenuAnimationDuration` for independent submenu animation control
- **feat**: Add `maxSubmenuDepth` config to limit nesting depth
- **feat**: Add `ContextMenuAnimations.slideLeft` animation for left-opening submenus
- **feat**: Auto-select slideRight/slideLeft animation based on submenu open direction
- **refactor**: Restructure overlay into `ContextMenuRoot` + `_ContextMenuPanel` architecture
- **example**: Add submenu playground controls (animation, delays, offset, max depth)
- **example**: Add Share (2-level nested) and Export As submenu demo items

## 0.6.1

- **fix**: Use post-frame measurement for accurate menu positioning with custom widget items
- **refactor**: Replace pre-calculated menu size with actual rendered size measurement via `GlobalKey`
- **example**: Add volume slider and theme color palette custom menu items

## 0.6.0

- **feat**: Add `ContextMenuItem.custom()` for rendering custom widgets inside menu items
- **feat**: Custom items support interactive widgets like `Switch`, `Checkbox`, `Slider` without auto-closing the menu
- **feat**: Add `customHeight` parameter for custom items to override default item height
- **refactor**: Restructure example app with separation of concerns (models, pages, widgets folders)

## 0.5.1

- **feat**: Add `closeRootContextMenu()` helper function for explicitly closing menus
- **feat**: Add `isRootContextMenuOpen()` helper function to check if a menu is currently open
- **docs**: Add manual control examples to README with new helper functions

## 0.5.0

- **fix**: Allow click events to pass through to underlying widgets when menu is open - clicking outside the menu now closes it AND triggers the clicked widget in a single action

## 0.4.3

- **fix**: Support async callbacks in onTap to prevent UI blocking when menu items execute asynchronous operations
- **fix**: Execute onTap callbacks in microtask to avoid blocking the event loop during heavy synchronous operations
- **fix**: Improve menu closing behavior - clicking outside the menu now closes it immediately without delay

## 0.4.2

- **fix**: Fix menu item onTap callback and prevent new menu from being immediately closed

## 0.4.1

- **fix**: Fix menu item onTap callback not being triggered due to pointer event handling

## 0.4.0

- **BREAKING**: Rename `showContextMenu` to `showRootContextMenu` to avoid naming conflicts
- **feat**: Add `boxShadow` parameter to `ContextMenuConfig` for custom shadow styling
- **feat**: Add playground controls for customizing box shadow (blur, spread, offset, opacity, color)
- **fix**: Ensure Material widget is present when using custom boxShadow to prevent InkWell errors

## 0.3.1

- **feat**: Add `builder` parameter to `ContextMenuArea` for correct context handling
- **feat**: Add `iconWidth` and `iconSpacing` config options for precise icon sizing
- **fix**: Menu width calculation now uses actual content width instead of always using maxWidth
- **docs**: Add `ContextMenuArea` and disabled items documentation to README

## 0.3.0

- **feat**: Add `itemBorderRadius` for rounded corners on menu item hover backgrounds
- **feat**: Add `itemMargin` for spacing around individual menu items
- **feat**: Add `dividerMargin` for vertical spacing around dividers
- **feat**: Add `menuPadding` for padding inside menu container
- **feat**: Add playground controls for all new styling options
- **fix**: Improve menu size calculation to include all margins and paddings

## 0.2.0

- **feat**: Add `screenPadding` parameter to control minimum distance from screen edges
- **feat**: Add playground controls for adjusting screen padding in real-time

## 0.1.0

Initial release with core features:

- Manual trigger context menu with `showRootContextMenu()`
- Flexible icon support (Material Icons, SVG, custom widgets)
- 8 built-in animations + custom animation support
- Customizable styling (colors, sizes, elevation, border radius)
- Adjustable menu width (minWidth, maxWidth)
- Web-like click behavior (single click closes menu and triggers action)
- Automatic overflow prevention
- Interactive example playground
