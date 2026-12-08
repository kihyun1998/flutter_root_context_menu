import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_root_context_menu/flutter_root_context_menu.dart';

import 'package:example/main.dart';

void main() {
  testWidgets(
    'playground builds and opens its context menu on secondary click',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MyApp());

      expect(find.text('Context Menu Playground'), findsOneWidget);
      expect(find.text('Playground Area'), findsOneWidget);
      expect(isRootContextMenuOpen(), isFalse);
      expect(find.text('Copy'), findsNothing);

      await tester.tap(find.text('Playground Area'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), isTrue);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      closeRootContextMenu();
      await tester.pumpAndSettle();
      expect(isRootContextMenuOpen(), isFalse);
    },
  );
}
