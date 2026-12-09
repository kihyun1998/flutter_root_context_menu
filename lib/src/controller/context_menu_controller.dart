import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/context_menu_item.dart';
import '../models/context_menu_config.dart';
import '../widgets/context_menu_overlay.dart';

typedef _Menu = ({OverlayEntry entry, VoidCallback? onClose});

/// Singleton controller for managing context menu state globally.
class RootContextMenuController {
  static final RootContextMenuController _instance =
      RootContextMenuController._internal();

  factory RootContextMenuController() => _instance;

  RootContextMenuController._internal();

  _Menu? _openMenu;

  /// Shows a context menu at the specified position.
  ///
  /// [onClose] runs once when this menu closes, whatever closes it; see
  /// `showRootContextMenu` for the close paths and the order of callbacks.
  ///
  /// When a menu is already open and this is called during a build, layout or
  /// paint, the whole call waits until the frame ends, since closing that menu
  /// waits too (see [hideMenu]): until then [isMenuOpen] reports the menu being
  /// replaced. If the overlay found from [context] is gone by then, the open
  /// menu still closes and nothing new is shown.
  void showMenu({
    required BuildContext context,
    required Offset position,
    required List<ContextMenuItem> items,
    ContextMenuConfig? config,
    Rect? areaConstraints,
    String? title,
    bool useBarrier = false,
    bool barrierPassesSecondaryClick = false,
    VoidCallback? onClose,
  }) {
    final overlay = Overlay.of(context);
    final effectiveConfig = config ?? const ContextMenuConfig();
    final menu = (
      entry: OverlayEntry(
        builder: (context) => ContextMenuRoot(
          position: position,
          items: items,
          config: effectiveConfig,
          areaConstraints: areaConstraints,
          title: title,
          useBarrier: useBarrier,
          barrierPassesSecondaryClick: barrierPassesSecondaryClick,
        ),
      ),
      onClose: onClose,
    );

    if (isMenuOpen && _inPersistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => _replaceOpenMenu(overlay, menu),
        debugLabel: 'RootContextMenuController.showMenu',
      );
      return;
    }
    _replaceOpenMenu(overlay, menu);
  }

  void _replaceOpenMenu(OverlayState overlay, _Menu menu) {
    while (isMenuOpen) {
      hideMenu();
    }
    if (!overlay.mounted) return;
    _openMenu = menu;
    overlay.insert(menu.entry);
  }

  /// Hides the currently displayed menu if any, then runs its `onClose`.
  ///
  /// Called during a build, layout or paint, such as when
  /// `ContextMenuRouteObserver` sees a page removed from a `Navigator(pages:)`,
  /// it closes the menu once the
  /// frame ends instead, so that `onClose` may call `setState`. Until then
  /// [isMenuOpen] stays true. That later close closes only the menu open when
  /// this was called: it does nothing if that menu has closed or been replaced
  /// by then.
  ///
  /// An exception thrown by `onClose` is reported to
  /// [FlutterError.reportError] and not rethrown, so the caller's close path
  /// goes on.
  void hideMenu() {
    final menu = _openMenu;
    if (menu == null) return;
    if (_inPersistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (identical(_openMenu?.entry, menu.entry)) _close(menu);
      }, debugLabel: 'RootContextMenuController.hideMenu');
      return;
    }
    _close(menu);
  }

  @pragma('vm:notify-debugger-on-exception')
  void _close(_Menu menu) {
    _openMenu = null;
    menu.entry.remove();
    final onClose = menu.onClose;
    if (onClose == null) return;
    try {
      onClose();
    } catch (exception, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: exception,
          stack: stack,
          library: 'flutter_root_context_menu',
          context: ErrorDescription('while calling onClose of a context menu'),
        ),
      );
    }
  }

  /// Returns true if a menu is currently open.
  bool get isMenuOpen => _openMenu != null;

  bool get _inPersistentCallbacks =>
      SchedulerBinding.instance.schedulerPhase ==
      SchedulerPhase.persistentCallbacks;
}
