import 'package:flutter/widgets.dart';

import 'controller/context_menu_controller.dart';
import 'models/context_menu_config.dart';
import 'models/context_menu_item.dart';
import 'widgets/context_menu_area.dart';

/// Shows a context menu at the specified position.
///
/// This is a convenience function that automatically retrieves
/// the area constraints from the nearest [ContextMenuArea] ancestor.
///
/// Example:
/// ```dart
/// GestureDetector(
///   onSecondaryTapDown: (details) {
///     showRootContextMenu(
///       context: context,
///       position: details.globalPosition,
///       items: [
///         ContextMenuItem(label: 'Copy', onTap: () {}),
///         ContextMenuItem(label: 'Paste', onTap: () {}),
///       ],
///     );
///   },
///   child: Text('Right click me'),
/// )
/// ```
///
/// When [useBarrier] is true, widgets outside the menu stop receiving hover,
/// click and scroll input while the menu is open. A click outside still closes
/// the menu, but that click is consumed and does not reach the widget below it.
/// Set [barrierPassesSecondaryClick] to let a secondary (right) click outside
/// the menu reach the widget below as well, so one right-click elsewhere closes
/// this menu and can open the next one.
///
/// [onClose] runs once when this menu closes, whatever closes it:
/// [closeRootContextMenu], a pointer down outside the menu, an item tap, a
/// route change seen by `ContextMenuRouteObserver`, or another
/// [showRootContextMenu] call that replaces this menu. It never runs during the
/// call that opened the menu. It runs after the menu is removed, so
/// [isRootContextMenuOpen] returns false inside it unless the callback opens a
/// menu itself. After an item tap, it runs before the item's `onTap`. When this
/// menu is being replaced and [onClose] opens a menu, that menu is closed in
/// turn, its own `onClose` runs, and the replacing menu is the one shown. So
/// when this menu's [onClose] opens a menu every time it runs, replacing this
/// menu loops without end.
/// An exception thrown by [onClose] is reported to `FlutterError.reportError`
/// and not rethrown, so whatever closed the menu goes on: a tapped item's
/// `onTap` still runs and a replacing menu is still shown.
///
/// A close requested during a build, layout or paint, such as a route change
/// seen by `ContextMenuRouteObserver` when a page is removed from a
/// `Navigator(pages:)`, waits until the frame ends: the menu is removed and
/// [onClose] runs then, so [onClose] may call `setState`. Until then
/// [isRootContextMenuOpen] returns true. If the menu has already closed, or
/// been replaced, by then, that close does nothing. A call that replaces an
/// open menu during a build, layout or paint waits until the frame ends as a
/// whole, so the replaced menu's [onClose] runs after that call returns.
void showRootContextMenu({
  required BuildContext context,
  required Offset position,
  required List<ContextMenuItem> items,
  ContextMenuConfig? config,
  String? title,
  bool useBarrier = false,
  bool barrierPassesSecondaryClick = false,
  VoidCallback? onClose,
}) {
  // Get area constraints from the nearest ContextMenuArea
  final areaConstraints = ContextMenuArea.of(context);

  RootContextMenuController().showMenu(
    context: context,
    position: position,
    items: items,
    config: config,
    areaConstraints: areaConstraints,
    title: title,
    useBarrier: useBarrier,
    barrierPassesSecondaryClick: barrierPassesSecondaryClick,
    onClose: onClose,
  );
}

/// Closes the currently open context menu if any.
///
/// This is a convenience function that explicitly closes any active context menu.
/// Useful when you need to programmatically close the menu, such as:
/// - Before navigating to a new screen
/// - When handling custom gestures or events
/// - When the app state changes and the menu should be dismissed
///
/// Example:
/// ```dart
/// // Close menu before navigation
/// closeRootContextMenu();
/// Navigator.push(context, MaterialPageRoute(builder: (_) => NewPage()));
///
/// // Close menu on custom event
/// void onCustomEvent() {
///   closeRootContextMenu();
///   // Handle event...
/// }
/// ```
///
/// Note: The menu is automatically closed when:
/// - User clicks outside the menu
/// - User selects a menu item
/// - Navigation routes change (if ContextMenuRouteObserver is registered)
///
/// Called during a build, layout or paint, it closes the menu once the frame
/// ends instead; see
/// [showRootContextMenu].
void closeRootContextMenu() {
  RootContextMenuController().hideMenu();
}

/// Checks if a context menu is currently open.
///
/// Returns `true` if a menu is currently displayed, `false` otherwise. A menu
/// whose close was requested during a build, layout or paint counts as open
/// until the frame ends; see [showRootContextMenu].
///
/// Example:
/// ```dart
/// if (isRootContextMenuOpen()) {
///   print('Menu is open');
///   closeRootContextMenu();
/// }
/// ```
bool isRootContextMenuOpen() {
  return RootContextMenuController().isMenuOpen;
}
