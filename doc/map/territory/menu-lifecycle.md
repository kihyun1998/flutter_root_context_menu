# Menu lifecycle

## What it is
Opening and closing the one root context menu. A process-wide singleton controller holds at most one `OverlayEntry`; showing a menu always removes the previous one first, and every close path ends in the same `hideMenu`. The three public helpers and the route observer are thin callers of that controller.

## Governing decisions
**None.** No decision records exist. [#2](https://github.com/kihyun1998/flutter_root_context_menu/issues/2)'s implementation decisions ("no new overlay entry", "single source of lifecycle") constrain this area from the barrier side; they are recorded under [outside-input](outside-input.md).

## Design model
From reading the source:
- At most one menu exists at a time: `RootContextMenuController.showMenu` calls `hideMenu` until no menu is open before inserting (`context_menu_controller.dart — showMenu`; the loop is explained below).
- "Open" means exactly "the controller holds an entry": `isMenuOpen => _openMenu != null`, where `_openMenu` is one record of the entry and its `onClose`, so a callback cannot outlive its entry. Everything drawn for a menu (panels, outside layer, barrier) lives inside that one entry, so removing it removes all of them.
- Close paths, all calling `RootContextMenuController().hideMenu()`: an outside pointer-down (`ContextMenuRoot.build` → `ContextMenuOutsideLayer.onPointerDown`), a tap on an enabled non-submenu item (`_ContextMenuItemWidgetState.build`), `closeRootContextMenu`, any navigator push/pop/remove/replace when `ContextMenuRouteObserver` is registered, and a new `showMenu`. Command for the tool-visible half: `git grep -n 'hideMenu()' -- lib`.
- `hideMenu` clears `_openMenu`, removes the entry, then runs `onClose` (#16). Clearing first is what lets the callback see `isMenuOpen == false`, open a menu of its own, and never run twice if a close path re-enters.
- An exception from `onClose` is caught in `hideMenu` and reported through `FlutterError.reportError` (library `flutter_root_context_menu`), then `hideMenu` returns normally, as `ChangeNotifier.notifyListeners` does for a throwing listener (Flutter 3.41.9 `foundation/change_notifier.dart` lines 433-448). Without it, a throw ends the caller's close path: the item tap never schedules `onTap`, and a replacing `showMenu` never inserts its entry; the controller state is already cleared either way. Tests: group 'onClose', the two "an onClose that throws" cases.
- `hideMenu` carries `@pragma('vm:notify-debugger-on-exception')` so a debugger set to break on uncaught exceptions still stops at a throwing `onClose`: to the Dart VM a caught exception is not unhandled, and before 8a2ab92 the item-tap path's throw reached `GestureRecognizer.invokeCallback`, which carries the same pragma (Flutter 3.41.9 `gestures/recognizer.dart` line 325; `ChangeNotifier.notifyListeners` too, `foundation/change_notifier.dart` line 409). Measured with a same-shape Dart program (a callback that throws, caught in the calling method), Dart 3.11.5, `dart --enable-vm-service=0 --pause-isolates-on-unhandled-exceptions`: without the pragma it runs to the end (exit 0); with it the isolate pauses at the throw (killed by a 20 s timeout, exit 124). Measured on the real `hideMenu` too, Flutter 3.41.9: a widget test whose `onClose` throws, run with `flutter test --start-paused` and the isolate's exception pause mode set to `Unhandled` over the VM service protocol, paused at the throw with `RootContextMenuController.hideMenu` the next frame; with the pragma removed the test ran to the end. The pragma changes nothing at run time without a debugger, and the suite holds nothing for it: a test cannot read an annotation in Flutter (no `dart:mirrors`), and the probe above needs a VM service client.
- `showMenu` calls `hideMenu` in a loop until no menu is open, then inserts. A single call would let an `onClose` that opens a menu during replacement leave that menu's entry in the overlay with the controller no longer holding it; the loop closes it in turn and runs its `onClose`. Consequence: a `showMenu` call returns before any of its own menu's callbacks run, so a caller may set "my menu is open" after the call. Cost: an `onClose` that reopens a menu every time it runs makes a replacing `showMenu` loop without end.
- The entry goes into `Overlay.of(context)`, the nearest overlay to the caller's context, not the root overlay.
- `ContextMenuRoot`'s state (submenu stack, timers) dies with the entry; `dispose` cancels every timer.

## Code
- `lib/src/controller/context_menu_controller.dart — RootContextMenuController.showMenu, hideMenu, isMenuOpen`
- `lib/src/context_menu_helpers.dart — showRootContextMenu, closeRootContextMenu, isRootContextMenuOpen`
- `lib/src/controller/context_menu_route_observer.dart — ContextMenuRouteObserver.didPush, didPop, didRemove, didReplace`
- `lib/src/widgets/context_menu_overlay.dart — ContextMenuRoot, _ContextMenuRootState.dispose`
- `test/flutter_root_context_menu_test.dart — group 'Context Menu Helper Functions', group 'onClose'`

## Reference behaviour
**None.** Never compared against Flutter's `MenuAnchor` / `PopupMenuButton` lifecycle (see `docs/agents/thegraph.md` for that reference).

## Cross-cutting invariants
- [Global coordinates](../invariant/global-coordinates.md): the entry goes into the nearest overlay, and positions are placed as if that overlay started at the screen origin.

## Blast radius
- [Outside input](outside-input.md): the barrier relies on living inside this one entry so that every close path also removes it; a second entry or a close path that skips `hideMenu` leaves an invisible blocking layer.
- [Submenu tree](submenu-tree.md): its timers are owned by `ContextMenuRoot` and only cancelled by `dispose`; a lifecycle that kept the state alive across menus would leak timers that fire into a stale stack.
- [Menu items](menu-items.md): an item tap closes the menu before running `onTap` in a microtask; changing the close order changes what the callback sees (`isRootContextMenuOpen` is already false inside it) and the documented order "`onClose` before `onTap`" (README, `showRootContextMenu` doc comment).
- [Package release](package-release.md): the helpers and controller are public API; a signature change is a breaking release.

## Known holes / open
- Two menus cannot coexist (one per process), including across separate overlays or windows. Unclear whether that is intended for multi-`Navigator` apps.
- Plan's known limitations (`plan.md` §10): a window resize or rotation while open leaves the menu where it was; nothing listens to `didChangeMetrics`.
- No keyboard dismissal (Escape) exists (`plan.md` §10).
- An entry that leaves with its `Overlay` (the overlay disposed with no `hideMenu`) runs no `onClose` then, and the controller still reports the menu open until the next `hideMenu` (read from the code, not tested). Not one of #16's close paths.
