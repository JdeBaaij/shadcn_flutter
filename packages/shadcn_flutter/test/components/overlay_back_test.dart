import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Opens [page] on a second route, so a test can see whether back popped it.
/// The [DrawerOverlay] lies above the Navigator, or in the page itself when
/// [layerInPage] is true.
Future<NavigatorState> _pumpPage(
  WidgetTester tester,
  WidgetBuilder page, {
  bool layerInPage = false,
}) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ShadcnApp(
      navigatorKey: navigator,
      builder: (context, child) => layerInPage
          ? child!
          : Overlay.wrap(child: DrawerOverlay(child: child!)),
      home: const Text('home'),
    ),
  );
  navigator.currentState!.push(
    PageRouteBuilder<Object?>(
      pageBuilder: (context, _, _) {
        final content = Center(
          child: Column(
            children: [
              const Text('page'),
              Builder(builder: page),
            ],
          ),
        );
        return layerInPage ? DrawerOverlay(child: content) : content;
      },
    ),
  );
  await _settle(tester);
  return navigator.currentState!;
}

/// Pumps long enough for every overlay animation. An open popover keeps
/// asking for frames, so pumpAndSettle would never return.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> _open(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await _settle(tester);
}

Future<void> _pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _settle(tester);
}

Widget _popoverButton({
  bool barrierDismissable = true,
  ValueChanged<OverlayCompleter<void>>? onOpened,
}) {
  return Builder(
    builder: (context) => PrimaryButton(
      onPressed: () {
        final popover = showOverlay<void>(
          context,
          PopoverConfiguration(
            alignment: Alignment.topCenter,
            barrierDismissable: barrierDismissable,
          ),
          adaptive: false,
          builder: (context) => const Text('popover'),
        );
        onOpened?.call(popover);
      },
      child: const Text('open popover'),
    ),
  );
}

Widget _sheetButton({
  Widget? content,
  String name = 'sheet',
  bool barrierDismissible = true,
  ValueChanged<OverlayCompleter<String?>>? onOpened,
}) {
  return Builder(
    builder: (context) => PrimaryButton(
      onPressed: () {
        final sheet = showOverlay<String>(
          context,
          SheetConfiguration(barrierDismissible: barrierDismissible),
          builder: (context) => SizedBox(
            height: 300,
            child: Column(children: [Text(name), ?content]),
          ),
        );
        onOpened?.call(sheet);
      },
      child: Text('open $name'),
    ),
  );
}

void main() {
  testWidgets('back closes a popover and then the page', (tester) async {
    await _pumpPage(tester, (context) => _popoverButton());
    await _open(tester, 'open popover');

    await _pressBack(tester);
    expect(find.text('popover'), findsNothing);
    expect(find.text('page'), findsOneWidget);

    await _pressBack(tester);
    expect(find.text('page'), findsNothing);
  });

  testWidgets('back does nothing while a popover is not dismissable', (
    tester,
  ) async {
    late OverlayCompleter<void> popover;
    await _pumpPage(
      tester,
      (context) => _popoverButton(
        barrierDismissable: false,
        onOpened: (opened) => popover = opened,
      ),
    );
    await _open(tester, 'open popover');

    await _pressBack(tester);
    expect(find.text('popover'), findsOneWidget);
    expect(find.text('page'), findsOneWidget);

    popover.close();
    await _settle(tester);
  });

  testWidgets('a popover that is removed or closed at once frees the page', (
    tester,
  ) async {
    late OverlayCompleter<void> popover;
    for (final close in [() => popover.remove(), () => popover.close(true)]) {
      await _pumpPage(
        tester,
        (context) => _popoverButton(onOpened: (opened) => popover = opened),
      );
      await _open(tester, 'open popover');
      close();
      await _settle(tester);
      expect(find.text('popover'), findsNothing);

      await _pressBack(tester);
      expect(find.text('page'), findsNothing);
    }
  });

  testWidgets('a popover closes when its page is popped from code', (
    tester,
  ) async {
    final navigator = await _pumpPage(
      tester,
      (context) => _popoverButton(barrierDismissable: false),
    );
    await _open(tester, 'open popover');
    navigator.pop('result of the page');
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('popover'), findsNothing);
  });

  for (final layerInPage in [false, true]) {
    group(
      'with the DrawerOverlay ${layerInPage ? 'in' : 'above'} the page',
      () {
        testWidgets('back closes a sheet and then the page', (tester) async {
          Object? result = 'not closed';
          await _pumpPage(
            tester,
            (context) => _sheetButton(
              onOpened: (sheet) => sheet.future.then((value) => result = value),
            ),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');

          await _pressBack(tester);
          expect(find.text('sheet'), findsNothing);
          expect(find.text('page'), findsOneWidget);
          expect(result, isNull);

          await _pressBack(tester);
          expect(find.text('page'), findsNothing);
        });

        testWidgets('a sheet with a typed result slides out on back', (
          tester,
        ) async {
          await _pumpPage(
            tester,
            (context) => _sheetButton(),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');
          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('sheet'), findsOneWidget);
          await _settle(tester);
          expect(find.text('sheet'), findsNothing);
        });

        testWidgets('back does nothing while a sheet is not dismissible', (
          tester,
        ) async {
          await _pumpPage(
            tester,
            (context) => _sheetButton(barrierDismissible: false),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');
          await _pressBack(tester);
          expect(find.text('sheet'), findsOneWidget);
          expect(find.text('page'), findsOneWidget);
        });

        testWidgets('back closes stacked sheets one by one', (tester) async {
          await _pumpPage(
            tester,
            (context) => _sheetButton(content: _sheetButton(name: 'upper')),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');
          await _open(tester, 'open upper');

          await _pressBack(tester);
          expect(find.text('upper'), findsNothing);
          expect(find.text('sheet'), findsOneWidget);

          await _pressBack(tester);
          expect(find.text('sheet'), findsNothing);
          expect(find.text('page'), findsOneWidget);
        });

        testWidgets('back closes a popover in a sheet before the sheet', (
          tester,
        ) async {
          await _pumpPage(
            tester,
            (context) => _sheetButton(content: _popoverButton()),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');
          await _open(tester, 'open popover');

          await _pressBack(tester);
          expect(find.text('popover'), findsNothing);
          expect(find.text('sheet'), findsOneWidget);

          await _pressBack(tester);
          expect(find.text('sheet'), findsNothing);
          expect(find.text('page'), findsOneWidget);
        });

        testWidgets('a page popped from code keeps its result to itself', (
          tester,
        ) async {
          Object? result = 'not closed';
          final navigator = await _pumpPage(
            tester,
            (context) => _sheetButton(
              barrierDismissible: false,
              onOpened: (sheet) => sheet.future.then((value) => result = value),
            ),
            layerInPage: layerInPage,
          );
          await _open(tester, 'open sheet');
          navigator.pop(42);
          await _settle(tester);
          expect(tester.takeException(), isNull);
          expect(find.text('sheet'), findsNothing);
          expect(result, isNot(42));
        });
      },
    );
  }
}
