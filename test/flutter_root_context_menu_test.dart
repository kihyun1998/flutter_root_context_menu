import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_root_context_menu/flutter_root_context_menu.dart';

void main() {
  group('Context Menu Helper Functions', () {
    testWidgets('closeRootContextMenu closes an open menu', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContextMenuArea(
              builder: (context) => GestureDetector(
                onTap: () {
                  showRootContextMenu(
                    context: context,
                    position: const Offset(100, 100),
                    items: [
                      ContextMenuItem(
                        label: 'Test Item',
                        onTap: () {},
                      ),
                    ],
                  );
                },
                child: const Text('Tap me'),
              ),
            ),
          ),
        ),
      );

      // Open menu
      await tester.tap(find.text('Tap me'));
      await tester.pumpAndSettle();

      // Verify menu is open
      expect(isRootContextMenuOpen(), true);
      expect(find.text('Test Item'), findsOneWidget);

      // Close menu explicitly
      closeRootContextMenu();
      await tester.pumpAndSettle();

      // Verify menu is closed
      expect(isRootContextMenuOpen(), false);
      expect(find.text('Test Item'), findsNothing);
    });

    testWidgets('isRootContextMenuOpen returns false when no menu is open',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));

      expect(isRootContextMenuOpen(), false);
    });

    testWidgets('isRootContextMenuOpen returns true when menu is open',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ContextMenuArea(
              builder: (context) => GestureDetector(
                onTap: () {
                  showRootContextMenu(
                    context: context,
                    position: const Offset(100, 100),
                    items: [
                      ContextMenuItem(
                        label: 'Test Item',
                        onTap: () {},
                      ),
                    ],
                  );
                },
                child: const Text('Tap me'),
              ),
            ),
          ),
        ),
      );

      // Menu not open initially
      expect(isRootContextMenuOpen(), false);

      // Open menu
      await tester.tap(find.text('Tap me'));
      await tester.pumpAndSettle();

      // Menu should be open
      expect(isRootContextMenuOpen(), true);
    });
  });
  group('useBarrier', () {
    const targetCenter = Offset(400, 400);
    const emptySpot = Offset(700, 50);

    late int targetTaps;
    late int targetHoverEnters;
    late int itemTaps;
    late int targetScrolls;

    Future<void> pumpAndOpen(WidgetTester tester, {bool? useBarrier}) async {
      targetTaps = 0;
      targetHoverEnters = 0;
      itemTaps = 0;
      targetScrolls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  child: Builder(
                    builder: (context) => GestureDetector(
                      onTap: () {
                        final items = [
                          ContextMenuItem(
                            label: 'Test Item',
                            onTap: () => itemTaps++,
                          ),
                        ];
                        if (useBarrier == null) {
                          showRootContextMenu(
                            context: context,
                            position: const Offset(10, 10),
                            items: items,
                          );
                        } else {
                          showRootContextMenu(
                            context: context,
                            position: const Offset(10, 10),
                            items: items,
                            useBarrier: useBarrier,
                          );
                        }
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
                Positioned(
                  left: targetCenter.dx - 50,
                  top: targetCenter.dy - 50,
                  width: 100,
                  height: 100,
                  child: Listener(
                    onPointerSignal: (event) {
                      if (event is PointerScrollEvent) targetScrolls++;
                    },
                    child: MouseRegion(
                      onEnter: (_) => targetHoverEnters++,
                      child: GestureDetector(
                        onTap: () => targetTaps++,
                        child: const ColoredBox(color: Colors.blue),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(isRootContextMenuOpen(), true);
    }

    Future<void> hoverTarget(WidgetTester tester) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.addPointer(location: emptySpot);
      await tester.pump();
      await gesture.moveTo(targetCenter);
      await tester.pump();
    }

    Future<void> scrollTarget(WidgetTester tester) async {
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(targetCenter));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 50)));
      await tester.pump();
    }

    tearDown(closeRootContextMenu);

    testWidgets(
        'on: tap outside closes the menu without reaching widgets below',
        (tester) async {
      await pumpAndOpen(tester, useBarrier: true);

      await tester.tapAt(targetCenter);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), false);
      expect(targetTaps, 0);
    });

    testWidgets('on: hover outside does not reach widgets below',
        (tester) async {
      await pumpAndOpen(tester, useBarrier: true);

      await hoverTarget(tester);

      expect(targetHoverEnters, 0);
    });

    testWidgets('on: scroll outside does not reach widgets below',
        (tester) async {
      await pumpAndOpen(tester, useBarrier: true);

      await scrollTarget(tester);

      expect(targetScrolls, 0);
    });

    testWidgets('on: menu items still work', (tester) async {
      await pumpAndOpen(tester, useBarrier: true);

      await tester.tap(find.text('Test Item'));
      await tester.pumpAndSettle();

      expect(itemTaps, 1);
      expect(isRootContextMenuOpen(), false);
    });

    testWidgets('on: closing the menu removes the barrier', (tester) async {
      await pumpAndOpen(tester, useBarrier: true);

      closeRootContextMenu();
      await tester.pumpAndSettle();
      await tester.tapAt(targetCenter);
      await tester.pump();

      expect(targetTaps, 1);
    });

    testWidgets(
        'default: tap outside closes the menu and reaches widgets below',
        (tester) async {
      await pumpAndOpen(tester);

      await tester.tapAt(targetCenter);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), false);
      expect(targetTaps, 1);
    });

    testWidgets('default: hover outside reaches widgets below', (tester) async {
      await pumpAndOpen(tester);

      await hoverTarget(tester);

      expect(targetHoverEnters, 1);
    });

    testWidgets('default: scroll outside reaches widgets below',
        (tester) async {
      await pumpAndOpen(tester);

      await scrollTarget(tester);

      expect(targetScrolls, 1);
    });
  });
  group('barrierPassesSecondaryClick', () {
    const firstSpot = Offset(100, 100);
    const secondSpot = Offset(400, 400);
    const emptySpot = Offset(700, 300);

    late int menusOpened;
    late int areaTaps;
    late int areaHoverEnters;
    late int appPointerDowns;

    Future<void> pumpArea(
      WidgetTester tester, {
      required bool useBarrier,
      required bool passSecondary,
    }) async {
      menusOpened = 0;
      areaTaps = 0;
      areaHoverEnters = 0;
      appPointerDowns = 0;
      await tester.pumpWidget(
        Listener(
          onPointerDown: (_) => appPointerDowns++,
          child: MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    width: 600,
                    height: 600,
                    child: Builder(
                      builder: (context) => MouseRegion(
                        onEnter: (_) => areaHoverEnters++,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => areaTaps++,
                          onSecondaryTapDown: (details) {
                            menusOpened++;
                            showRootContextMenu(
                              context: context,
                              position: details.globalPosition,
                              useBarrier: useBarrier,
                              barrierPassesSecondaryClick: passSecondary,
                              items: [
                                ContextMenuItem(
                                  label: 'Menu $menusOpened',
                                  onTap: () {},
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tapAt(firstSpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Menu 1'), findsOneWidget);
      appPointerDowns = 0;
    }

    tearDown(closeRootContextMenu);

    testWidgets('on: one right-click elsewhere reopens the menu there',
        (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: true);

      await tester.tapAt(secondSpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), true);
      expect(find.text('Menu 1'), findsNothing);
      expect(find.text('Menu 2'), findsOneWidget);
      final menuTopLeft = tester.getTopLeft(find.text('Menu 2'));
      expect(menuTopLeft.dx, greaterThanOrEqualTo(secondSpot.dx));
      expect(menuTopLeft.dy, greaterThanOrEqualTo(secondSpot.dy));
    });

    testWidgets('on: widgets above the overlay see the right-click once',
        (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: true);

      await tester.tapAt(secondSpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(appPointerDowns, 1);
    });

    testWidgets('on: left-click outside is still blocked', (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: true);

      await tester.tapAt(secondSpot);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), false);
      expect(areaTaps, 0);
    });

    testWidgets('on: hover outside is still blocked', (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: true);
      areaHoverEnters = 0;

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.addPointer(location: emptySpot);
      await tester.pump();
      await gesture.moveTo(secondSpot);
      await tester.pump();

      expect(areaHoverEnters, 0);
    });

    testWidgets('on: right-click where nothing listens just closes the menu',
        (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: true);

      await tester.tapAt(emptySpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), false);
      expect(menusOpened, 1);
    });

    testWidgets('off: right-click elsewhere only closes the barrier menu',
        (tester) async {
      await pumpArea(tester, useBarrier: true, passSecondary: false);

      await tester.tapAt(secondSpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(isRootContextMenuOpen(), false);
      expect(menusOpened, 1);
    });

    testWidgets('without useBarrier: right-click elsewhere reopens as before',
        (tester) async {
      await pumpArea(tester, useBarrier: false, passSecondary: true);

      await tester.tapAt(secondSpot, buttons: kSecondaryButton);
      await tester.pumpAndSettle();

      expect(find.text('Menu 2'), findsOneWidget);
      expect(appPointerDowns, 1);
    });
  });
  group('onClose', () {
    const itemLabel = 'Item A';
    const outsideSpot = Offset(700, 500);

    late List<String> log;
    late BuildContext homeContext;
    late GlobalKey<NavigatorState> navigatorKey;

    Future<void> pumpApp(WidgetTester tester) async {
      log = [];
      navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: [ContextMenuRouteObserver()],
          home: Scaffold(
            body: Builder(
              builder: (context) {
                homeContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
    }

    Future<void> open(
      WidgetTester tester, {
      String name = 'A',
      VoidCallback? onClose,
      bool withOnClose = true,
    }) async {
      showRootContextMenu(
        context: homeContext,
        position: const Offset(10, 10),
        items: [
          ContextMenuItem(
            label: 'Item $name',
            onTap: () => log.add('onTap $name'),
          ),
        ],
        onClose:
            withOnClose ? (onClose ?? () => log.add('onClose $name')) : null,
      );
      await tester.pumpAndSettle();
    }

    tearDown(closeRootContextMenu);

    Future<List<FlutterErrorDetails>> captureReportedErrors(
      Future<void> Function() body,
    ) async {
      final reported = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = reported.add;
      try {
        await body();
      } finally {
        FlutterError.onError = previous;
      }
      return reported;
    }

    void expectReportedOnCloseError(
      List<FlutterErrorDetails> reported,
      Object error,
    ) {
      expect(reported, hasLength(1));
      expect(reported.single.exception, same(error));
      expect(reported.single.stack, isNotNull);
      expect(reported.single.library, 'flutter_root_context_menu');
      expect(reported.single.context.toString(), contains('onClose'));
    }

    testWidgets(
        'closeRootContextMenu runs onClose once, after the menu is closed',
        (tester) async {
      await pumpApp(tester);
      bool? openInsideOnClose;
      await open(tester, onClose: () {
        openInsideOnClose = isRootContextMenuOpen();
        log.add('onClose A');
      });

      closeRootContextMenu();
      closeRootContextMenu();
      await tester.pumpAndSettle();

      expect(log, ['onClose A']);
      expect(openInsideOnClose, false);
      expect(isRootContextMenuOpen(), false);
      expect(find.text(itemLabel), findsNothing);
    });

    testWidgets('a pointer down outside the menu runs onClose once',
        (tester) async {
      await pumpApp(tester);
      await open(tester);

      await tester.tapAt(outsideSpot);
      await tester.pumpAndSettle();

      expect(log, ['onClose A']);
      expect(isRootContextMenuOpen(), false);
    });

    testWidgets('an item tap runs onClose once, before the item onTap',
        (tester) async {
      await pumpApp(tester);
      await open(tester);

      await tester.tap(find.text(itemLabel));
      await tester.pumpAndSettle();

      expect(log, ['onClose A', 'onTap A']);
      expect(isRootContextMenuOpen(), false);
    });

    group('route observer', () {
      late Route<void> secondRoute;

      Future<void> pushSecondRoute(WidgetTester tester) async {
        secondRoute = MaterialPageRoute<void>(
          builder: (_) => const Text('Second'),
        );
        navigatorKey.currentState!.push(secondRoute);
        await tester.pumpAndSettle();
      }

      testWidgets('push runs onClose once', (tester) async {
        await pumpApp(tester);
        await open(tester);

        navigatorKey.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => const Text('Second')),
        );
        await tester.pumpAndSettle();

        expect(log, ['onClose A']);
        expect(isRootContextMenuOpen(), false);
      });

      testWidgets('pop runs onClose once', (tester) async {
        await pumpApp(tester);
        await pushSecondRoute(tester);
        await open(tester);

        navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();

        expect(log, ['onClose A']);
        expect(isRootContextMenuOpen(), false);
      });

      testWidgets('remove runs onClose once', (tester) async {
        await pumpApp(tester);
        await pushSecondRoute(tester);
        await open(tester);

        navigatorKey.currentState!.removeRoute(secondRoute);
        await tester.pumpAndSettle();

        expect(log, ['onClose A']);
        expect(isRootContextMenuOpen(), false);
      });

      testWidgets('replace runs onClose once', (tester) async {
        await pumpApp(tester);
        await pushSecondRoute(tester);
        await open(tester);

        navigatorKey.currentState!.replace(
          oldRoute: secondRoute,
          newRoute:
              MaterialPageRoute<void>(builder: (_) => const Text('Third')),
        );
        await tester.pumpAndSettle();

        expect(log, ['onClose A']);
        expect(isRootContextMenuOpen(), false);
      });
    });

    testWidgets('a second menu replacing the first runs only the first onClose',
        (tester) async {
      await pumpApp(tester);
      await open(tester, name: 'A');

      await open(tester, name: 'B');

      expect(log, ['onClose A']);
      expect(isRootContextMenuOpen(), true);
      expect(find.text('Item A'), findsNothing);
      expect(find.text('Item B'), findsOneWidget);
    });

    testWidgets(
        'a menu opened by onClose while another replaces it is not left behind',
        (tester) async {
      await pumpApp(tester);
      await open(tester, name: 'A', onClose: () {
        log.add('onClose A');
        showRootContextMenu(
          context: homeContext,
          position: const Offset(10, 10),
          items: [ContextMenuItem(label: 'Item B', onTap: () {})],
          onClose: () => log.add('onClose B'),
        );
        log.add('B shown');
      });

      await open(tester, name: 'C');

      expect(log, ['onClose A', 'B shown', 'onClose B']);
      expect(find.text('Item B'), findsNothing);
      expect(find.text('Item C'), findsOneWidget);

      closeRootContextMenu();
      await tester.pumpAndSettle();

      expect(log, ['onClose A', 'B shown', 'onClose B', 'onClose C']);
      expect(isRootContextMenuOpen(), false);
      expect(find.text('Item B'), findsNothing);
      expect(find.text('Item C'), findsNothing);
    });

    testWidgets(
        'an onClose that throws on an item tap is reported and the item onTap still runs',
        (tester) async {
      await pumpApp(tester);
      final error = StateError('onClose failed');
      await open(tester, onClose: () => throw error);

      final reported = await captureReportedErrors(() async {
        await tester.tap(find.text(itemLabel));
        await tester.pumpAndSettle();
      });

      expect(log, ['onTap A']);
      expect(isRootContextMenuOpen(), false);
      expect(find.text(itemLabel), findsNothing);
      expectReportedOnCloseError(reported, error);
    });

    testWidgets(
        'an onClose that throws on replacement is reported and the new menu still shows',
        (tester) async {
      await pumpApp(tester);
      final error = StateError('onClose failed');
      await open(tester, name: 'A', onClose: () => throw error);

      final reported =
          await captureReportedErrors(() => open(tester, name: 'B'));

      expect(isRootContextMenuOpen(), true);
      expect(find.text('Item A'), findsNothing);
      expect(find.text('Item B'), findsOneWidget);
      expectReportedOnCloseError(reported, error);
    });

    testWidgets('a menu without onClose opens and closes as before',
        (tester) async {
      await pumpApp(tester);
      await open(tester, withOnClose: false);
      expect(find.text(itemLabel), findsOneWidget);

      await tester.tap(find.text(itemLabel));
      await tester.pumpAndSettle();

      expect(log, ['onTap A']);
      expect(isRootContextMenuOpen(), false);
      expect(find.text(itemLabel), findsNothing);
    });

    group('a close requested during a build', () {
      late StateSetter rebuildHome;
      VoidCallback? duringBuild;

      Future<void> pumpBuildApp(WidgetTester tester) async {
        log = [];
        duringBuild = null;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  homeContext = context;
                  rebuildHome = setState;
                  final action = duringBuild;
                  duringBuild = null;
                  action?.call();
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        );
      }

      void runDuringNextBuild(VoidCallback action) {
        duringBuild = action;
        rebuildHome(() {});
      }

      void openMenu(String name, {VoidCallback? onClose}) {
        showRootContextMenu(
          context: homeContext,
          position: const Offset(10, 10),
          items: [ContextMenuItem(label: 'Item $name', onTap: () {})],
          onClose: onClose ??
              () => log.add(
                    'onClose $name in ${SchedulerBinding.instance.schedulerPhase.name}',
                  ),
        );
      }

      testWidgets(
          'removing a page under Navigator(pages:) runs onClose once after the frame, where setState works',
          (tester) async {
        var showSecondPage = true;
        var closeCount = 0;
        late StateSetter setPages;
        late BuildContext secondPageContext;
        SchedulerPhase? phaseInOnClose;
        bool? openInOnClose;
        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                setPages = setState;
                return Column(
                  children: [
                    Text('Closed $closeCount'),
                    Expanded(
                      child: Navigator(
                        observers: [ContextMenuRouteObserver()],
                        onDidRemovePage: (_) {},
                        pages: [
                          const MaterialPage<void>(
                            key: ValueKey('first'),
                            child: Text('First page'),
                          ),
                          if (showSecondPage)
                            MaterialPage<void>(
                              key: const ValueKey('second'),
                              child: Builder(
                                builder: (context) {
                                  secondPageContext = context;
                                  return const Text('Second page');
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        showRootContextMenu(
          context: secondPageContext,
          position: const Offset(10, 10),
          items: [ContextMenuItem(label: 'Item A', onTap: () {})],
          onClose: () {
            phaseInOnClose = SchedulerBinding.instance.schedulerPhase;
            openInOnClose = isRootContextMenuOpen();
            setPages(() => closeCount++);
          },
        );
        await tester.pumpAndSettle();
        expect(find.text('Item A'), findsOneWidget);

        setPages(() => showSecondPage = false);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(closeCount, 1);
        expect(phaseInOnClose, SchedulerPhase.postFrameCallbacks);
        expect(openInOnClose, false);
        expect(find.text('Closed 1'), findsOneWidget);
        expect(isRootContextMenuOpen(), false);
        expect(find.text('Item A'), findsNothing);
      });

      testWidgets(
          'an explicit close after a deferred one and before it runs runs onClose once',
          (tester) async {
        await pumpBuildApp(tester);
        openMenu('A');
        await tester.pumpAndSettle();
        bool? openBeforeExplicitClose;

        runDuringNextBuild(() {
          SchedulerBinding.instance.addPostFrameCallback((_) {
            openBeforeExplicitClose = isRootContextMenuOpen();
            log.add('explicit close');
            closeRootContextMenu();
          });
          closeRootContextMenu();
          log.add('deferred close requested');
        });
        await tester.pumpAndSettle();

        expect(log, [
          'deferred close requested',
          'explicit close',
          'onClose A in postFrameCallbacks',
        ]);
        expect(openBeforeExplicitClose, true);
        expect(isRootContextMenuOpen(), false);
        expect(find.text('Item A'), findsNothing);
      });

      testWidgets('a deferred close does not close a menu opened after it',
          (tester) async {
        await pumpBuildApp(tester);
        openMenu('A');
        await tester.pumpAndSettle();

        runDuringNextBuild(() {
          SchedulerBinding.instance.addPostFrameCallback((_) => openMenu('B'));
          closeRootContextMenu();
        });
        await tester.pumpAndSettle();

        expect(log, ['onClose A in postFrameCallbacks']);
        expect(isRootContextMenuOpen(), true);
        expect(find.text('Item A'), findsNothing);
        expect(find.text('Item B'), findsOneWidget);
      });

      testWidgets(
          'a menu replacing another during a build is shown once the replaced menu has closed, with no menu left behind',
          (tester) async {
        await pumpBuildApp(tester);
        openMenu('A', onClose: () {
          log.add(
            'onClose A in ${SchedulerBinding.instance.schedulerPhase.name}',
          );
          openMenu('C');
        });
        await tester.pumpAndSettle();

        runDuringNextBuild(() {
          openMenu('B');
          log.add('B requested, open: ${isRootContextMenuOpen()}');
        });
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(log, [
          'B requested, open: true',
          'onClose A in postFrameCallbacks',
          'onClose C in postFrameCallbacks',
        ]);
        expect(find.text('Item A'), findsNothing);
        expect(find.text('Item C'), findsNothing);
        expect(find.text('Item B'), findsOneWidget);

        closeRootContextMenu();
        await tester.pumpAndSettle();

        expect(log.last, 'onClose B in idle');
        expect(isRootContextMenuOpen(), false);
        expect(find.text('Item B'), findsNothing);
      });

      testWidgets(
          'a menu opened during a build with no menu open is shown at once',
          (tester) async {
        late StateSetter rebuildRoot;
        VoidCallback? duringRootBuild;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              rebuildRoot = setState;
              final action = duringRootBuild;
              duringRootBuild = null;
              action?.call();
              return MaterialApp(
                home: Builder(
                  builder: (context) {
                    homeContext = context;
                    return const SizedBox.expand();
                  },
                ),
              );
            },
          ),
        );
        log = [];
        bool? openAfterCall;

        duringRootBuild = () {
          openMenu('A');
          openAfterCall = isRootContextMenuOpen();
        };
        rebuildRoot(() {});
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(openAfterCall, true);
        expect(find.text('Item A'), findsOneWidget);
      });

      testWidgets(
          'a menu replacing another during a build closes the other and is not shown when its overlay is gone after the frame',
          (tester) async {
        late StateSetter rebuildRoot;
        var showApp = true;
        VoidCallback? duringRootBuild;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              rebuildRoot = setState;
              final action = duringRootBuild;
              duringRootBuild = null;
              action?.call();
              if (!showApp) return const SizedBox.shrink();
              return MaterialApp(
                home: Builder(
                  builder: (context) {
                    homeContext = context;
                    return const SizedBox.expand();
                  },
                ),
              );
            },
          ),
        );
        log = [];
        openMenu('A');
        await tester.pumpAndSettle();

        duringRootBuild = () => openMenu('B');
        rebuildRoot(() => showApp = false);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(log, ['onClose A in postFrameCallbacks']);
        expect(isRootContextMenuOpen(), false);
        expect(find.text('Item B'), findsNothing);
      });
    });
  });
}
