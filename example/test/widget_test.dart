import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_root_context_menu/flutter_root_context_menu.dart';

import 'package:example/main.dart';

Future<void> pumpPlayground(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const MyApp());

  expect(find.text('Playground Area'), findsOneWidget);
  expect(isRootContextMenuOpen(), isFalse);
  expect(find.text('Copy'), findsNothing);
}

Future<void> expectSecondaryClickOpensMenu(
  WidgetTester tester,
  Offset position, {
  List<String> items = const ['Copy', 'Delete'],
}) async {
  await tester.tapAt(position, buttons: kSecondaryButton);
  await tester.pumpAndSettle();

  expect(isRootContextMenuOpen(), isTrue);
  for (final item in items) {
    expect(find.text(item), findsOneWidget);
  }

  closeRootContextMenu();
  await tester.pumpAndSettle();
  expect(isRootContextMenuOpen(), isFalse);
}

void main() {
  testWidgets(
    'playground builds and opens its context menu on secondary click',
    (tester) async {
      await pumpPlayground(tester, const Size(1280, 800));

      expect(find.text('Context Menu Playground'), findsOneWidget);

      await expectSecondaryClickOpensMenu(
        tester,
        tester.getCenter(find.text('Playground Area')),
      );
    },
  );

  testWidgets(
    'narrow playground fits without overflow and opens its context menu',
    (tester) async {
      await pumpPlayground(tester, const Size(800, 600));

      expect(tester.takeException(), isNull);

      final area = tester.getRect(find.byType(ContextMenuArea));
      await expectSecondaryClickOpensMenu(
        tester,
        area.bottomRight - const Offset(4, 4),
      );
    },
  );

  testWidgets(
    'narrow second page fits without overflow and opens its context menu',
    (tester) async {
      await pumpPlayground(tester, const Size(800, 600));

      final button = find.text('Test Route Observer');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Second Screen'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final area = tester.getRect(find.byType(ContextMenuArea));
      await expectSecondaryClickOpensMenu(
        tester,
        area.bottomRight - const Offset(4, 4),
        items: const ['Action 1', 'Action 2'],
      );
    },
  );
}
