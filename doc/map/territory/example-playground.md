# Example playground

## What it is
The example app shipped under `example/`: a playground page whose control panel edits every option and a demo menu that uses every item kind, a "Test Route Observer" button that opens the second page 3 seconds after the press so a menu opened in between is closed by `ContextMenuRouteObserver`, plus a second page that shows auto-close on navigation and a delayed close that closes only the menu that page opened, tracked with `onClose`.

## Governing decisions
**None.**

## Design model
From reading the source and CHANGELOG:
- Each feature release adds a matching control-panel section (CHANGELOG `example` lines for 0.7.0, 0.9.0, 0.10.0, 0.11.0).
- `PlaygroundSettings` holds the state the control panel edits; `PlaygroundContent` builds the `ContextMenuConfig` and opens the menu from inside a `ContextMenuArea`.
- `MyApp` registers `ContextMenuRouteObserver`; `SecondPage` demonstrates it.
- Depends on the package by `path: ../` (`example/pubspec.yaml`).
- `PlaygroundContent`'s content is a `Column` inside `Center` → `SingleChildScrollView`, under an opaque `GestureDetector`: centred when it fits, scrolling when it does not, and a right-click anywhere in the red-bordered area still reaches the `GestureDetector`. At widths of 800 or less `PlaygroundPage` stacks the playground (flex 2) over the control panel (flex 3), and before the scroll view the `Column` overflowed at the bottom by 223 px at 800x600, 103 px at 800x900 and 143 px at 600x800 with Segoe UI loaded as `Roboto`, and by 223, 103 and 203 px under flutter_test's font (measured 2026-12-08). The wide layout's positions are the same with and without the scroll view (1280x800, measured 2026-12-08).
- `SecondPage` had the same shape and the same overflow: a centred `Column` with no scroll, which overflowed at the bottom by 142 px at 800x600 and by 42 px at 1280x700 under flutter_test's font (measured 2026-12-08), and by 30 px at 800x600 with Segoe UI loaded as `Roboto`, none at 1280x700 or 1280x800 (conductor, on 756f149, 2026-12-08). Its `Column` now sits in `Center` → `SingleChildScrollView` inside the body's coloured `Container`, so it is centred when it fits and scrolls when it does not, and the `Container` still fills the body under the `GestureDetector`, so a right-click anywhere in the body opens the menu. The narrow-layout test opens it from the playground and clicks the bottom-right corner of its `ContextMenuArea`.
- `SecondPage`'s "Close Menu (3s delay)" button closes, 3 seconds later, only the menu `SecondPage` opened: it sets a flag after its `showRootContextMenu` call returns and clears it in that call's `onClose`, and the timer closes the menu only while the flag is set. The flag is set after the call, not before, because a call that replaces an open menu runs the old menu's `onClose` inside it; that holds because `SecondPage` calls from a gesture handler, not during a build, layout or paint, where the replacement waits until the frame ends and the old `onClose` runs after the call returns (#18, [menu lifecycle](menu-lifecycle.md)). Before, the timer called `closeRootContextMenu()` unconditionally and closed another page's menu opened within the 3 seconds (before 3 s open, after 3 s closed; second-page worker's proving agent, on 756f149, 2026-12-08). Pressing the button while `SecondPage`'s menu is open closes that menu at once, since a pointer-down outside the menu closes it ([Outside input](outside-input.md)): the menu the timer closes is one opened after the press (measured in a widget test, 2026-12-08).
- `PlaygroundContent`'s "Test Route Observer" button pushes `SecondPage` 3 seconds after the press, and until the push is disabled and labelled "Opening the second page in 3 seconds...". The notice is the button's label and not a SnackBar because the app has one `ScaffoldMessenger`, whose queue `SecondPage`'s delayed-close SnackBar shares: a SnackBar shown here and closed through its controller at the push hit `assert(_snackBars.first == controller)` (Flutter's `scaffold.dart:341`) whenever it was queued behind that one or swiped away, and the push never ran (measured in a widget test and the proving agent's probes, 2026-12-09). The delay is there because a menu open when the button is pressed is closed by that press, a pointer-down outside the menu ([Outside input](outside-input.md)), before the route changes: with an immediate push, `ContextMenuRouteObserver` never closed a menu in this demo (conductor's probe on 616c822, 1280x800, menu opened 150 px right of the button, 2026-12-08). The menu the observer closes is one opened within the 3 seconds. Without `ContextMenuRouteObserver` registered in `MyApp`, that menu is still open after the push (measured in a widget test, 2026-12-09).
- `ControlPanel` is a fixed 300 px column; each switch row is an `Expanded` label beside a `Switch`, so a label that does not fit wraps instead of overflowing. With `Text` + `Spacer` + `Switch`, flutter_test's font (every glyph one em wide) overflowed the row at `control_panel.dart:68` by 20 px; with Segoe UI loaded as `Roboto` the same row fit (measured 2026-12-08).

## Code
- `example/lib/main.dart — MyApp`
- `example/lib/models/playground_settings.dart — PlaygroundSettings`
- `example/lib/pages/playground_page.dart — PlaygroundPage`
- `example/lib/pages/second_page.dart — SecondPage`
- `example/lib/widgets/control_panel.dart — ControlPanel` (one `_build…Section` per feature: `grep -n '_build.*Section()' example/lib/widgets/control_panel.dart`)
- `example/lib/widgets/playground_content.dart — PlaygroundContent`

## Reference behaviour
**None.**

## Cross-cutting invariants
**None.**

## Blast radius
- [Package release](package-release.md): `example/` is published with the package and is what pub.dev shows as the example.

## Known holes / open
- `example/test/widget_test.dart` is a smoke test: on a 1280x800 surface (wide layout) and on an 800x600 one (narrow layout) it pumps `MyApp`, opens the menu with a secondary click on the playground, and sees its items; the 800x600 surface also opens `SecondPage` and checks it the same way. The narrow case also checks that nothing overflows and clicks the bottom-right corner of the `ContextMenuArea`, outside the scrolled `Column`, so it fails if the right-click target shrinks to the content. Two 1280x800 cases cover the "Test Route Observer" button: a menu opened after the press is open until the push and closed by it, a second press while the push is pending pushes `SecondPage` once and the button works again after going back, and the push still happens while `SecondPage`'s delayed-close SnackBar is showing. Two 1280x800 cases cover `SecondPage`'s delayed close: a playground menu opened after the press is still open 3 seconds later, and a `SecondPage` menu opened after the press is closed by it.
- A window resize across `PlaygroundPage`'s 800 px breakpoint while the "Test Route Observer" push is pending loses the push: the layout switch builds `PlaygroundContent` in a new place, its `State` is disposed, and the timer's `mounted` check returns, so no page opens and no error is raised (Second Screen 0, the pending label gone; conductor's probe on bb1ad13, 1280x800 to 800x600 one second after the press, 2026-12-09; route-hint worker's proving agent first). The `State` being remade on a layout switch predates the delayed push and also resets the control panel's `_darkMode` and `_volume`. Left open at ask-it (the person's choice): fixing it means keeping `PlaygroundContent`'s identity across the two layouts in `playground_page.dart`.
