import 'package:flutter/material.dart';
import '../models/context_menu_item.dart';
import '../models/context_menu_config.dart';
import '../widgets/context_menu_overlay.dart';

/// Singleton controller for managing context menu state globally.
class RootContextMenuController {
  static final RootContextMenuController _instance =
      RootContextMenuController._internal();

  factory RootContextMenuController() => _instance;

  RootContextMenuController._internal();

  ({OverlayEntry entry, VoidCallback? onClose})? _openMenu;

  /// Shows a context menu at the specified position.
  ///
  /// [onClose] runs once when this menu closes, whatever closes it; see
  /// `showRootContextMenu` for the close paths and the order of callbacks.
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
    while (isMenuOpen) {
      hideMenu();
    }

    final effectiveConfig = config ?? const ContextMenuConfig();

    final entry = OverlayEntry(
      builder: (context) => ContextMenuRoot(
        position: position,
        items: items,
        config: effectiveConfig,
        areaConstraints: areaConstraints,
        title: title,
        useBarrier: useBarrier,
        barrierPassesSecondaryClick: barrierPassesSecondaryClick,
      ),
    );

    _openMenu = (entry: entry, onClose: onClose);
    Overlay.of(context).insert(entry);
  }

  /// Hides the currently displayed menu if any, then runs its `onClose`.
  ///
  /// An exception thrown by `onClose` is reported to
  /// [FlutterError.reportError] and not rethrown, so the caller's close path
  /// goes on.
  @pragma('vm:notify-debugger-on-exception')
  void hideMenu() {
    final menu = _openMenu;
    if (menu == null) return;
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
}
