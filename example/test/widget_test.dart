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

const routeButton = 'Test Route Observer';
const routeButtonPending = 'Opening the second page in 3 seconds...';

Future<void> pressButton(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

Future<void> openSecondPage(WidgetTester tester) async {
  await pressButton(tester, routeButton);
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  expect(find.text('Second Screen'), findsOneWidget);
}

void main() {
  testWidgets(
    'route observer closes a menu opened while the second page is pending',
    (tester) async {
      await pumpPlayground(tester, const Size(1280, 800));

      await pressButton(tester, routeButton);
      expect(find.text('Second Screen'), findsNothing);
      expect(find.text(routeButtonPending), findsOneWidget);

      await tester.tapAt(
        tester.getCenter(find.text('Playground Area')),
        buttons: kSecondaryButton,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(isRootContextMenuOpen(), isTrue);
      expect(find.text('Copy'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2000));
      expect(isRootContextMenuOpen(), isTrue);
      expect(find.text('Second Screen'), findsNothing);

      await tester.pump(const Duration(milliseconds: 500));
      expect(isRootContextMenuOpen(), isFalse);

      await tester.pumpAndSettle();
      expect(find.text('Second Screen'), findsOneWidget);
      expect(find.text('Copy'), findsNothing);
    },
  );

  testWidgets(
    'a second press while the second page is pending pushes it once, and the button works again after going back',
    (tester) async {
      await pumpPlayground(tester, const Size(1280, 800));

      await pressButton(tester, routeButton);
      await tester.tap(find.text(routeButtonPending), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Second Screen'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Go Back'));
      await tester.pumpAndSettle();
      expect(find.text('Second Screen'), findsNothing);
      expect(find.text('Playground Area'), findsOneWidget);

      await openSecondPage(tester);
    },
  );

  testWidgets(
    "the second page opens while the second page's own delayed-close notice is showing",
    (tester) async {
      await pumpPlayground(tester, const Size(1280, 800));
      await openSecondPage(tester);
      await pressButton(tester, 'Close Menu (3s delay)');
      expect(find.text('Menu will close in 3 seconds...'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Go Back'));
      await tester.pumpAndSettle();
      expect(find.text('Menu will close in 3 seconds...'), findsOneWidget);

      await openSecondPage(tester);
    },
  );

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

      await openSecondPage(tester);
      expect(tester.takeException(), isNull);

      final area = tester.getRect(find.byType(ContextMenuArea));
      await expectSecondaryClickOpensMenu(
        tester,
        area.bottomRight - const Offset(4, 4),
        items: const ['Action 1', 'Action 2'],
      );
    },
  );

  testWidgets("second page's delayed close leaves another page's menu open", (
    tester,
  ) async {
    await pumpPlayground(tester, const Size(1280, 800));
    await openSecondPage(tester);

    final area = tester.getRect(find.byType(ContextMenuArea));
    await tester.tapAt(
      area.bottomRight - const Offset(4, 4),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    expect(isRootContextMenuOpen(), isTrue);

    await pressButton(tester, 'Close Menu (3s delay)');
    expect(isRootContextMenuOpen(), isFalse);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Go Back'));
    await tester.pumpAndSettle();
    expect(find.text('Second Screen'), findsNothing);

    await tester.tapAt(
      tester.getCenter(find.text('Playground Area')),
      buttons: kSecondaryButton,
    );
    await tester.pumpAndSettle();
    expect(isRootContextMenuOpen(), isTrue);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(isRootContextMenuOpen(), isTrue);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Menu closed!'), findsNothing);

    closeRootContextMenu();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets(
    "second page's delayed close closes its own menu opened after the press",
    (tester) async {
      await pumpPlayground(tester, const Size(1280, 800));
      await openSecondPage(tester);

      await pressButton(tester, 'Close Menu (3s delay)');
      final area = tester.getRect(find.byType(ContextMenuArea));
      await tester.tapAt(
        area.bottomRight - const Offset(4, 4),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      expect(isRootContextMenuOpen(), isTrue);
      expect(find.text('Action 1'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      expect(isRootContextMenuOpen(), isFalse);
      expect(find.text('Action 1'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Menu closed!'), findsOneWidget);

      await tester.pumpAndSettle(const Duration(seconds: 1));
    },
  );
}
